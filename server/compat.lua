-- What the native chat offers to other resources: exports, message hooks, modes, command suggestions.
local hooks, modes = {}, {}

-- exports['rsg-chat']:name and exports.chat:name (this resource provides 'chat').
local function export(name, fn)
    exports(name, fn)
    AddEventHandler(('__cfx_export_chat_%s'):format(name), function(set) set(fn) end)
end

export('addMessage', function(target, message)
    if message == nil then target, message = -1, target end
    if not target or not message then return end
    TriggerClientEvent('chat:addMessage', target, message)
end)

export('registerMessageHook', function(hook)
    hooks[#hooks + 1] = { fn = hook, resource = GetInvokingResource() }
end)

local function allowed(ace)
    local out = {}
    for _, id in ipairs(GetPlayers()) do if IsPlayerAceAllowed(id, ace) then out[#out + 1] = tonumber(id) end end
    return out
end

local function public(m)
    return { name = m.name, displayName = m.displayName, color = m.color or '#fff', isChannel = m.isChannel, isGlobal = m.isGlobal }
end

export('registerMode', function(m)
    if type(m) ~= 'table' or not m.name or not m.displayName or not m.cb or Chat.byId[m.name] then return false end
    m.resource = GetInvokingResource()
    modes[m.name] = m
    if not m.seObject then
        TriggerClientEvent('chat:addMode', -1, public(m))
    else
        for _, id in ipairs(allowed(m.seObject)) do TriggerClientEvent('chat:addMode', id, public(m)) end
    end
    return true
end)

function Chat.sendModes(src)
    for _, m in pairs(modes) do
        if not m.seObject or IsPlayerAceAllowed(src, m.seObject) then TriggerClientEvent('chat:addMode', src, public(m)) end
    end
end

-- Lets other resources see the message. Returns false when one stopped it, a list of players when one chose who gets it, or nil.
function Chat.runHooks(src, msg, mode)
    local stopped, to = false, nil
    local ref = {
        updateMessage = function(t)
            for k, v in pairs(t) do
                if k == 'template' then
                    local before = msg.template or '@default'
                    msg.template = tostring(v):gsub('{}', function() return before end)
                elseif k == 'params' then
                    msg.params = msg.params or {}
                    for pk, pv in pairs(v) do msg.params[pk] = pv end
                else
                    msg[k] = v
                    if k == 'args' then msg.plain = nil end -- colour codes from a resource count
                end
            end
        end,
        cancel = function() stopped = true end,
        setSeObject = function(ace) to = allowed(ace) end,
        setRouting = function(target)
            if type(target) == 'table' then to = target
            elseif target == -1 then to = {} for _, id in ipairs(GetPlayers()) do to[#to + 1] = tonumber(id) end
            else to = { target } end
        end,
    }
    local function call(fn, resource)
        local ok, err = pcall(fn, src, msg, ref)
        if not ok then print(('^1[rsg-chat] chat hook of %s failed: %s^0'):format(resource or '?', err)) end
    end
    for _, h in ipairs(hooks) do call(h.fn, h.resource) end
    local m = modes[mode]
    if m then call(m.cb, m.resource) end
    if stopped or type(msg.args) ~= 'table' then return false end
    TriggerEvent('chatMessage', src, #msg.args > 1 and msg.args[1] or '', msg.args[#msg.args])
    if WasEventCanceled() then return false end
    return to
end

-- A mode that another resource registered.
function Chat.sendMode(src, name, text)
    local m = modes[name]
    if not m or (m.seObject and not IsPlayerAceAllowed(src, m.seObject)) then return end
    text = Chat.check(src, text)
    if not text then return end
    local msg = { mode = name, src = src, plain = true, multiline = true, args = { Chat.playerName(src), text } }
    local to = Chat.runHooks(src, msg, name)
    if to == false then return end
    if not to then return TriggerClientEvent('chat:addMessage', -1, msg) end
    for _, id in ipairs(to) do TriggerClientEvent('chat:addMessage', id, msg) end
end

-- The native page's own event. Some pages of other resources still send it.
RegisterNetEvent('_chat:messageEntered', function(_, _, text, mode)
    if type(text) ~= 'string' then return end
    if type(mode) == 'string' and modes[mode] then return Chat.sendMode(source, mode, text) end
    Chat.send(source, Config.DefaultChannel, text)
end)

---------------------------------------------------------------- command suggestions
function Chat.suggest(src)
    local list = {}
    for _, c in ipairs(GetRegisteredCommands()) do
        if not HiddenCommand(c.name) and IsPlayerAceAllowed(src, ('command.%s'):format(c.name)) then list[#list + 1] = { name = '/' .. c.name, help = '' } end
    end
    TriggerClientEvent('chat:addSuggestions', src, list)
end

-- Many resources start at once, so this waits until it is quiet.
local waiting = 0
AddEventHandler('onServerResourceStart', function()
    waiting = waiting + 1
    local mine = waiting
    SetTimeout(1500, function()
        if mine ~= waiting then return end
        for _, id in ipairs(GetPlayers()) do Chat.suggest(tonumber(id)) end
    end)
end)

AddEventHandler('onResourceStop', function(resource)
    for i = #hooks, 1, -1 do if hooks[i].resource == resource then table.remove(hooks, i) end end
    for name, m in pairs(modes) do
        if m.resource == resource then
            modes[name] = nil
            TriggerClientEvent('chat:removeMode', -1, name)
        end
    end
end)

---------------------------------------------------------------- the native chat must not run as well
-- This resource provides 'chat', so its state alone says nothing: only another folder is the native chat.
local function nativeRuns()
    local me = GetCurrentResourceName()
    return GetResourceState('chat') == 'started' and GetResourcePath('chat') ~= GetResourcePath(me)
end
local function stopNative()
    if not nativeRuns() then return end
    if Config.StopNativeChat then StopResource('chat') end
    print(('^3[rsg-chat] The native chat was started too%s. Remove "ensure chat" from server.cfg.^0'):format(Config.StopNativeChat and ' and has been stopped' or ''))
end
CreateThread(function() Wait(1000) stopNative() end)
AddEventHandler('onServerResourceStart', function(name) if name == 'chat' then SetTimeout(500, stopNative) end end)
