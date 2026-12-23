-- The events and exports of the native chat, so other resources need no change.
local send = ChatUI.send

local function addMessage(message)
    if type(message) ~= 'table' then message = { args = { tostring(message) } } end
    send({ action = 'message', message = message })
end

local function addSuggestion(name, help, params)
    if type(name) == 'string' then send({ action = 'suggest', list = { { name = name, help = help, params = params } } }) end
end

for name, fn in pairs({ addMessage = addMessage, addSuggestion = addSuggestion }) do
    exports(name, fn)
    AddEventHandler(('__cfx_export_chat_%s'):format(name), function(set) set(fn) end)
end

RegisterNetEvent('chat:addMessage', addMessage)
RegisterNetEvent('chat:addSuggestion', addSuggestion)
RegisterNetEvent('chat:addSuggestions', function(list) send({ action = 'suggest', list = list }) end)
RegisterNetEvent('chat:removeSuggestion', function(name) send({ action = 'unsuggest', name = name }) end)
RegisterNetEvent('chat:addTemplate', function(id, html) send({ action = 'template', id = id, html = html }) end)
RegisterNetEvent('chat:addMode', function(mode) send({ action = 'mode', mode = mode }) end)
RegisterNetEvent('chat:removeMode', function(name) send({ action = 'unmode', name = type(name) == 'table' and name.name or name }) end)
RegisterNetEvent('chat:clear', function() send({ action = 'clear' }) end)
RegisterNetEvent('chatMessage', function(author, color, text) -- the oldest one
    addMessage({ color = color, args = author ~= '' and author ~= nil and { author, text } or { text } })
end)
-- What a server command prints for the player who ran it.
RegisterNetEvent('__cfx_internal:serverPrint', function(msg)
    print(msg)
    addMessage({ templateId = 'print', args = { msg } })
end)

---------------------------------------------------------------- command suggestions
local function own()
    local list = {}
    local function add(name, help, ...)
        if not name then return end
        local params = {}
        for _, p in ipairs({ ... }) do params[#params + 1] = { name = L(p), help = '' } end
        list[#list + 1] = { name = '/' .. name, help = help, params = params }
    end
    for _, c in ipairs(Config.Channels) do
        if c.to ~= 'staff' then
            add(c.command, L('cmd_' .. c.id), 'p_text')
            add(c.alias, L('cmd_' .. c.id), 'p_text')
        end
    end
    local C = Config.Commands
    add(C.pm, L('cmd_pm'), 'p_id', 'p_text')
    add(C.reply, L('cmd_reply'), 'p_text')
    add(C.ignore, L('cmd_ignore'), 'p_id')
    add(C.report, L('cmd_report'), 'p_text')
    add(C.clear, L('cmd_clear'))
    add(Config.ToggleCommand, L('key_toggle'))
    return list
end

function ChatUI.suggestions()
    local list = {}
    for _, c in ipairs(GetRegisteredCommands()) do
        if not HiddenCommand(c.name) and IsAceAllowed(('command.%s'):format(c.name)) then list[#list + 1] = { name = '/' .. c.name, help = '' } end
    end
    send({ action = 'suggest', list = list })
    send({ action = 'suggest', list = own() })
end

-- Staff commands only show for staff.
RegisterNetEvent('rsg-chat:client:access', function(data)
    local C = Config.Commands
    local list = {}
    for _, c in ipairs(Config.Channels) do
        if c.to == 'staff' then for _, n in ipairs({ c.command, c.alias }) do list[#list + 1] = { n, 'cmd_staff', 'p_text' } end end
    end
    if C.mute then list[#list + 1] = { C.mute, 'cmd_mute', 'p_id', 'p_minutes', 'p_reason' } end
    if C.unmute then list[#list + 1] = { C.unmute, 'cmd_unmute', 'p_id' } end
    if C.clearAll then list[#list + 1] = { C.clearAll, 'cmd_clearall' } end
    for _, e in ipairs(list) do
        if data.staff then
            local params = {}
            for i = 3, #e do params[#params + 1] = { name = L(e[i]), help = '' } end
            addSuggestion('/' .. e[1], L(e[2]), params)
        else
            send({ action = 'unsuggest', name = '/' .. e[1] })
        end
    end
end)

local waiting = 0
local function refresh()
    waiting = waiting + 1
    local mine = waiting
    SetTimeout(1500, function() if mine == waiting then ChatUI.suggestions() end end)
end
AddEventHandler('onClientResourceStart', refresh)
AddEventHandler('onClientResourceStop', refresh)
