-- Private messages, ignoring somebody, and reports to staff.
local C, notify = Config.Commands, Chat.notify
local lastFrom, reportedAt = {}, {}

local function label(src) return ('%s [%d]'):format(Chat.playerName(src), src) end

local function pm(src, target, text)
    if not target then return notify(src, 'err_player', 'error') end
    if target == src then return notify(src, 'err_self', 'warn') end
    text = Chat.check(src, text)
    if not text then return end
    if Chat.ignored[target] and Chat.ignored[target][src] and not Chat.isStaff(src) then return notify(src, 'err_ignored', 'warn') end
    TriggerClientEvent('chat:addMessage', target, { mode = 'pm', src = src, plain = true, incoming = true, args = { L('pm_from', label(src)), text } })
    TriggerClientEvent('chat:addMessage', src, { mode = 'pm', src = target, plain = true, args = { L('pm_to', label(target)), text } })
    lastFrom[target] = src
end

if C.pm then
    RegisterCommand(C.pm, function(src, args, raw)
        if src == 0 then return end
        local text = raw:match('^%S+%s+%S+%s+(.*)$')
        if not text then return notify(src, 'err_usage', 'warn', ('/%s [%s] [%s]'):format(C.pm, L('p_id'), L('p_text'))) end
        pm(src, Chat.player(args[1]), text)
    end, false)
end

if C.reply then
    RegisterCommand(C.reply, function(src, _, raw)
        if src == 0 then return end
        local text = Chat.rest(raw)
        if not lastFrom[src] then return notify(src, 'err_noreply', 'warn') end
        if text then pm(src, lastFrom[src], text) end
    end, false)
end

if C.ignore then
    RegisterCommand(C.ignore, function(src, args)
        if src == 0 then return end
        local target = Chat.player(args[1])
        if not target then return notify(src, 'err_player', 'error') end
        if target == src then return notify(src, 'err_self', 'warn') end
        local list = Chat.ignored[src] or {}
        Chat.ignored[src] = list
        list[target] = not list[target] or nil
        notify(src, list[target] and 'ignore_on' or 'ignore_off', 'info', label(target))
    end, false)
end

if C.report then
    RegisterCommand(C.report, function(src, _, raw)
        if src == 0 then return end
        local text = Chat.rest(raw)
        if not text then return notify(src, 'err_usage', 'warn', ('/%s [%s]'):format(C.report, L('p_text'))) end
        local wait = (reportedAt[src] or 0) + Config.ReportCooldown - os.time()
        if wait > 0 then return notify(src, 'err_wait', 'warn', wait) end
        text = Chat.check(src, text, true) -- a muted player can still ask for help
        if not text then return end
        reportedAt[src] = os.time()
        for _, id in ipairs(Chat.staff()) do
            TriggerClientEvent('chat:addMessage', id, { mode = 'report', src = src, plain = true, incoming = true, args = { ('%s / %s'):format(label(src), Chat.characterName(src)), text } })
            notify(id, 'report_new', 'warn', label(src))
        end
        TriggerEvent('rsg-chat:server:report', src, text) -- server-only: rsg-admin keeps it in its Reports tab
        notify(src, 'report_sent', 'success')
        Chat.log(Config.LogReport, 'report', { src = src, title = 'Player report', text = text, level = 'warn' })
    end, false)
end

function Chat.forget(src)
    lastFrom[src], reportedAt[src] = nil, nil
    for id, from in pairs(lastFrom) do if from == src then lastFrom[id] = nil end end
end
