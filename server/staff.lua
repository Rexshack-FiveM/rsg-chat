-- Mutes (kept in the database, so leaving does not help) and clearing the chat.
local C, notify = Config.Commands, Chat.notify
local mutes = {} -- [license] = { reason, expires }; expires 0 is permanent

local function license(src) return GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license') end

MySQL.ready(function()
    if Config.AutoDatabase then MySQL.query.await(LoadResourceFile(GetCurrentResourceName(), 'sql/rsg-chat.sql')) end
    MySQL.update.await('DELETE FROM rsg_chat_mutes WHERE expires > 0 AND expires < ?', { os.time() })
    for _, row in ipairs(MySQL.query.await('SELECT license, reason, expires FROM rsg_chat_mutes') or {}) do
        if not mutes[row.license] then mutes[row.license] = { reason = row.reason, expires = row.expires } end
    end
end)

function Chat.muted(src)
    local id = license(src)
    local m = id and mutes[id]
    if not m then return end
    if m.expires == 0 or m.expires > os.time() then return m end
    mutes[id] = nil
    MySQL.update('DELETE FROM rsg_chat_mutes WHERE license = ?', { id })
end

-- minutes 0 is permanent. by: the player who did it, 0 for the server.
function Chat.mute(src, minutes, reason, by)
    local id = license(src)
    if not id then return false end
    local now = os.time()
    local m = { reason = Chat.clean(reason, 150) or '-', expires = minutes > 0 and now + minutes * 60 or 0 }
    mutes[id] = m
    MySQL.query('REPLACE INTO rsg_chat_mutes (license, name, reason, admin, created, expires) VALUES (?, ?, ?, ?, ?, ?)',
        { id, Chat.clean(Chat.playerName(src), 90) or '?', m.reason, Chat.clean(Chat.playerName(by), 90) or '?', now, m.expires })
    if m.expires == 0 then notify(src, 'err_muted_perm', 'error') else notify(src, 'err_muted', 'error', minutes) end
    Chat.log(Config.LogMute, 'mute', { src = by > 0 and by or nil, target = src, title = 'Player muted in chat', level = 'admin',
        fields = { { name = 'Minutes', value = minutes == 0 and 'permanent' or minutes }, { name = 'Reason', value = m.reason } } })
    return true
end

function Chat.unmute(src, by)
    local id = license(src)
    if not id or not Chat.muted(src) then return false end
    mutes[id] = nil
    MySQL.update('DELETE FROM rsg_chat_mutes WHERE license = ?', { id })
    notify(src, 'unmuted_you', 'success')
    Chat.log(Config.LogMute, 'unmute', { src = by > 0 and by or nil, target = src, title = 'Player unmuted in chat', level = 'admin' })
    return true
end

local function staffCommand(name, fn)
    if not name then return end
    RegisterCommand(name, function(src, args)
        if not Chat.isStaff(src) then return notify(src, 'err_access', 'error') end
        fn(src, args)
    end, false)
end

staffCommand(C.mute, function(src, args)
    local target, minutes = Chat.player(args[1]), math.tointeger(tonumber(args[2] or 10))
    if not target then return notify(src, 'err_player', 'error') end
    if not minutes or minutes < 0 or minutes > 525600 then
        return notify(src, 'err_usage', 'warn', ('/%s [%s] [%s] [%s]'):format(C.mute, L('p_id'), L('p_minutes'), L('p_reason')))
    end
    if Chat.isStaff(target) and src ~= 0 and not IsPlayerAceAllowed(src, 'rsg.admin') then return notify(src, 'err_access', 'error') end
    if Chat.mute(target, minutes, table.concat(args, ' ', 3), src) then notify(src, 'muted_ok', 'success', Chat.playerName(target)) end
end)

staffCommand(C.unmute, function(src, args)
    local target = Chat.player(args[1])
    if not target then return notify(src, 'err_player', 'error') end
    if Chat.unmute(target, src) then notify(src, 'unmuted_ok', 'success', Chat.playerName(target)) else notify(src, 'mute_none', 'info') end
end)

staffCommand(C.clearAll, function(src)
    TriggerClientEvent('chat:clear', -1)
    Chat.system(-1, L('cleared'))
    Chat.log(Config.LogClear, 'clear', { src = src > 0 and src or nil, title = 'Chat cleared for everybody', level = 'admin' })
end)

-- For other server resources.
exports('Mute', function(src, minutes, reason)
    src, minutes = Chat.player(src), math.tointeger(tonumber(minutes))
    return src ~= nil and minutes ~= nil and minutes >= 0 and Chat.mute(src, minutes, tostring(reason or '-'), 0)
end)
exports('Unmute', function(src) src = Chat.player(src) return src ~= nil and Chat.unmute(src, 0) end)
exports('IsMuted', function(src) src = Chat.player(src) return src ~= nil and Chat.muted(src) ~= nil end)
exports('SystemMessage', function(target, text) Chat.system(target or -1, tostring(text)) end)
