-- Channels: who may write, who receives it, and the checks every message goes through. The other server files use the table Chat.
Chat = { core = exports['rsg-core'], byId = {}, ignored = {} } -- ignored[src] = { [other src] = true }, for this session
local core = Chat.core
local lastSent, recent, strikes, lastIn, lastCommand = {}, {}, {}, {}, {}
for _, c in ipairs(Config.Channels) do Chat.byId[c.id] = c end

---------------------------------------------------------------- helpers
function Chat.notify(src, key, kind, ...)
    if src == 0 then return print('[rsg-chat] ' .. L(key, ...)) end
    core:Notify(src, { description = L(key, ...), type = kind or 'info' })
end
local notify = Chat.notify

function Chat.log(on, event, data) if on then core:Log('chat', event, data) end end

function Chat.isStaff(src)
    if src == 0 then return true end
    for _, ace in ipairs(Config.StaffAces) do if IsPlayerAceAllowed(src, ace) then return true end end
    return false
end

-- A connected player from what somebody typed.
function Chat.player(v)
    v = math.tointeger(tonumber(v))
    return v and v > 0 and GetPlayerName(v) ~= nil and v or nil
end

function Chat.playerName(src) return src == 0 and 'console' or GetPlayerName(src) or '?' end
function Chat.characterName(src)
    local d = core:GetPlayerData(src)
    local c = d and d.charinfo
    return c and ('%s %s'):format(c.firstname or '', c.lastname or '') or Chat.playerName(src)
end

-- One line of valid text, or nil when nothing is left.
function Chat.clean(text, max)
    if type(text) ~= 'string' or #text > 4000 or not utf8.len(text) then return end
    text = text:gsub('%c', ' '):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    if text == '' then return end
    max = max or Config.MaxLength
    if utf8.len(text) > max then text = text:sub(1, utf8.offset(text, max + 1) - 1) end
    return text
end

local function jobOf(src)
    local job = core:GetJob(src)
    return job and job.name, job and job.label
end
local noJob, department = {}, {}
for _, j in ipairs(Config.NoJobChat) do noJob[j] = true end
for _, j in ipairs(Config.Department) do department[j] = true end

function Chat.mayUse(src, c)
    if c.to == 'staff' then return Chat.isStaff(src) end
    if c.to == 'job' then local j = jobOf(src) return j ~= nil and not noJob[j] end
    if c.to == 'department' then return department[jobOf(src) or ''] == true end
    return true
end

function Chat.staff()
    local out = {}
    for _, id in ipairs(GetPlayers()) do if Chat.isStaff(tonumber(id)) then out[#out + 1] = tonumber(id) end end
    return out
end

function Chat.near(src, range)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return { src } end
    local pos, bucket, out = GetEntityCoords(ped), GetPlayerRoutingBucket(src), {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local other = GetPlayerPed(id)
        if id == src or (other and other ~= 0 and GetPlayerRoutingBucket(id) == bucket and #(GetEntityCoords(other) - pos) <= range) then out[#out + 1] = id end
    end
    return out
end

local function receivers(src, c)
    if c.range then return Chat.near(src, c.range) end
    if c.to == 'staff' then return Chat.staff() end
    local mine, out = jobOf(src), {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        local ok = true
        if c.to then
            local j = jobOf(id)
            if c.to == 'job' then ok = j == mine else ok = department[j or ''] == true end
        end
        if ok then out[#out + 1] = id end
    end
    return out
end

function Chat.system(target, text) TriggerClientEvent('chat:addMessage', target, { mode = 'system', args = { text } }) end

---------------------------------------------------------------- checks
local function strike(src)
    local S, now = Config.Spam, os.time()
    if S.Strikes <= 0 or Chat.isStaff(src) then return end
    local s = strikes[src]
    if not s or now - s.at > 60 then s = { n = 0, at = now } strikes[src] = s end
    s.n = s.n + 1
    if s.n >= S.Strikes then
        strikes[src] = nil
        Chat.mute(src, S.MuteMinutes, 'spam', 0)
    end
end

local function tooFast(src, text)
    local S, now = Config.Spam, GetGameTimer()
    local r = recent[src]
    if not r then r = {} recent[src] = r end
    while r[1] and now - r[1].at > math.max(S.Seconds, S.RepeatSeconds) * 1000 do table.remove(r, 1) end
    local count, same, low = 0, 0, text:lower()
    for _, m in ipairs(r) do
        if now - m.at < S.Seconds * 1000 then count = count + 1 end
        if m.text == low and now - m.at < S.RepeatSeconds * 1000 then same = same + 1 end
    end
    if (r[#r] and now - r[#r].at < S.Gap) or count >= S.Count then return 'err_fast' end
    if same >= S.Repeat then return 'err_repeat' end
    r[#r + 1] = { at = now, text = low }
end

local function hasLink(text)
    local t = text:lower()
    return t:find('https?://') or t:find('www%.%w') or t:find('discord%.gg') or t:find('discord%.com/invite')
end

-- Masks the words from the config. Returns nil when the message has to be blocked.
local function filter(text)
    local low = text:lower() -- same length: only ASCII letters change
    for _, word in ipairs(Config.Words) do
        local from = 1
        while word ~= '' do
            local a, b = low:find(word, from, true)
            if not a then break end
            local alone = not low:sub(a - 1, a - 1):find('%w') and not low:sub(b + 1, b + 1):find('%w')
            if a == 1 then alone = not low:sub(b + 1, b + 1):find('%w') end
            if alone then
                if Config.WordAction == 'block' then return end
                text = text:sub(1, a - 1) .. ('*'):rep(b - a + 1) .. text:sub(b + 1)
            end
            from = b + 1
        end
    end
    return text
end

-- Everything that is the same for channels, private messages and reports. Returns the text to send, or nil (the player was told why).
function Chat.check(src, text, allowMuted)
    text = Chat.clean(text)
    if not text then return end
    if not core:GetCitizenId(src) then return notify(src, 'err_nochar', 'warn') end
    if not allowMuted then
        local m = Chat.muted(src)
        if m then
            if m.expires == 0 then notify(src, 'err_muted_perm', 'error') else notify(src, 'err_muted', 'error', math.ceil((m.expires - os.time()) / 60)) end
            return
        end
    end
    local err = tooFast(src, text)
    if err then
        notify(src, err, 'warn')
        return strike(src)
    end
    if not Chat.isStaff(src) and Config.BlockLinks and hasLink(text) then return notify(src, 'err_link', 'error') end
    text = filter(text)
    if not text then return notify(src, 'err_word', 'error') end
    return text
end

---------------------------------------------------------------- sending
local function pay(src, c)
    local price = Economy.Price('service', c.price)
    if price <= 0 then return 0 end
    for _, account in ipairs({ 'cash', 'bank' }) do
        if core:RemoveMoney(src, account, price, 'service:chat_ad') then
            Economy.Collect(price, 'service:chat_ad')
            return price, account
        end
    end
    notify(src, 'err_money', 'error', price)
end

function Chat.send(src, id, text)
    local c = Chat.byId[id]
    if not c then return end
    if not Chat.mayUse(src, c) then return notify(src, c.to == 'staff' and 'err_access' or 'err_nojob', 'error') end
    if not c.dead and core:IsDead(src) then return notify(src, 'err_dead', 'warn') end
    local now = os.time()
    lastSent[src] = lastSent[src] or {}
    local wait = c.cooldown and (lastSent[src][id] or 0) + c.cooldown - now or 0
    if wait > 0 and not Chat.isStaff(src) then return notify(src, 'err_wait', 'warn', wait) end
    text = Chat.check(src, text)
    if not text then return end

    local tag
    if c.to == 'job' then tag = select(2, jobOf(src)) end
    local author = c.name == 'player' and Chat.playerName(src) or Chat.characterName(src)
    if c.to == 'department' then author = ('%s (%s)'):format(author, select(2, jobOf(src)) or '') end
    local msg = { mode = id, src = src, plain = true, tag = tag, multiline = true, args = { author, text } }
    if c.roll then msg.result = math.random(2) == 1 and 'yes' or 'no' end
    local to = Chat.runHooks(src, msg, id) -- other resources may change, stop or reroute it
    if to == false then return end
    if c.price then
        local paid = pay(src, c)
        if not paid then return end
        Chat.log(Config.LogAd, 'ad', { src = src, title = 'Advert', text = text, level = 'info', fields = { { name = 'Price', value = '$' .. paid } } })
    end
    lastSent[src][id] = now
    for _, target in ipairs(to or receivers(src, c)) do
        if not (c.ignore and Chat.ignored[target] and Chat.ignored[target][src]) then TriggerClientEvent('chat:addMessage', target, msg) end
    end
    if c.bubble then
        local shown = msg.args[2] .. (msg.result and (' (%s)'):format(L('try_' .. msg.result)) or '')
        for _, target in ipairs(Chat.near(src, c.range or 20.0)) do TriggerClientEvent('rsg-chat:client:bubble', target, src, shown, c.color) end
    end
    if id == 'ooc' then Chat.log(Config.LogOoc, 'ooc', { src = src, title = 'OOC', text = text }) end
    TriggerEvent('rsg-chat:server:message', src, id, text)
end

-- The text after the command, as typed.
local function rest(raw) return (raw:match('^%S+%s+(.*)$')) end
Chat.rest = rest

for _, c in ipairs(Config.Channels) do
    for _, name in ipairs({ c.command, c.alias }) do
        RegisterCommand(name, function(src, _, raw)
            local text = rest(raw)
            if src == 0 then
                text = c.id == 'say' and Chat.clean(text)
                if text then Chat.system(-1, text) print('[rsg-chat] ' .. text) end
                return
            end
            if text then Chat.send(src, c.id, text) else notify(src, 'err_usage', 'warn', ('/%s [%s]'):format(name, L('p_text'))) end
        end, false)
    end
end

RegisterNetEvent('rsg-chat:server:send', function(id, text)
    if type(id) ~= 'string' or type(text) ~= 'string' then return end
    if Chat.byId[id] then Chat.send(source, id, text) else Chat.sendMode(source, id, text) end
end)

---------------------------------------------------------------- what a player can use
function Chat.sync(src)
    local list = {}
    for _, c in ipairs(Config.Channels) do
        if Chat.mayUse(src, c) then
            local tag
            if c.to == 'job' then tag = select(2, jobOf(src)) end
            list[#list + 1] = { id = c.id, tag = tag }
        end
    end
    TriggerClientEvent('rsg-chat:client:access', src, { channels = list, staff = Chat.isStaff(src), id = src, name = core:GetCitizenId(src) and Chat.characterName(src) or '' })
end
AddEventHandler('rsg-core:server:playerLoaded', function(src) Chat.sync(src) end)
AddEventHandler('rsg-core:server:jobChanged', function(src) Chat.sync(src) end)

-- The page of a player has loaded. Other resources listen to this event too (it is the native chat's), to send their suggestions.
RegisterNetEvent('chat:init', function()
    local src = source
    local now = GetGameTimer()
    if lastIn[src] and now - lastIn[src] < 2000 then return end
    lastIn[src] = now
    Chat.sync(src)
    Chat.sendModes(src)
    Chat.suggest(src)
end)

---------------------------------------------------------------- typing dots
local typing, typedAt = {}, {}
local function typingStop(src)
    for _, id in ipairs(typing[src] or {}) do TriggerClientEvent('rsg-chat:client:typing', id, src, false) end
    typing[src] = nil
end
RegisterNetEvent('rsg-chat:server:typing', function(on)
    local src = source
    if on ~= true then return typingStop(src) end
    local now = GetGameTimer()
    if not Config.Typing or typing[src] or (typedAt[src] and now - typedAt[src] < 500) or not core:GetCitizenId(src) then return end
    typedAt[src] = now
    typing[src] = Chat.near(src, 20.0)
    for _, id in ipairs(typing[src]) do if id ~= src then TriggerClientEvent('rsg-chat:client:typing', id, src, true) end end
end)

---------------------------------------------------------------- unknown commands, joining and leaving
AddEventHandler('__cfx_internal:commandFallback', function(command)
    local src = source
    CancelEvent()
    if type(src) ~= 'number' or src < 1 or type(command) ~= 'string' then return end
    local now = GetGameTimer()
    if lastCommand[src] and now - lastCommand[src] < 500 then return end
    lastCommand[src] = now
    -- Old resources read their commands from the chat event and cancel it.
    TriggerEvent('chatMessage', src, Chat.playerName(src), '/' .. command)
    if not WasEventCanceled() then notify(src, 'err_unknown', 'warn', Chat.clean(command:match('^%S+') or '', 40) or '') end
end)

local function presence(src, key)
    if not Config.ShowJoins then return end
    local text = L(key, Chat.playerName(src))
    if Config.ShowJoins == 'all' then return Chat.system(-1, text) end
    for _, id in ipairs(Chat.staff()) do if id ~= src then Chat.system(id, text) end end
end
AddEventHandler('playerJoining', function() presence(source, 'joined') end)

-- Server IDs are used again, so nothing of the old player may stay.
AddEventHandler('playerDropped', function()
    local src = source
    presence(src, 'left')
    typingStop(src)
    lastSent[src], recent[src], strikes[src], lastIn[src], lastCommand[src], typedAt[src] = nil, nil, nil, nil, nil, nil
    Chat.ignored[src] = nil
    for _, list in pairs(Chat.ignored) do list[src] = nil end
    if Chat.forget then Chat.forget(src) end
end)
AddEventHandler('rsg-core:server:playerUnloaded', function(src) typingStop(src) end)
