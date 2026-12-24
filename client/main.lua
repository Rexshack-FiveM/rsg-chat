-- Opening and closing the chat, and what the page asks for.
ChatUI = { open = false }
local ready, queue, pressed = false, {}, false
local PREFS = 'prefs'

-- The page may not have loaded yet: keep the messages until it has.
function ChatUI.send(msg)
    if ready then return SendNUIMessage(msg) end
    if #queue < 300 then queue[#queue + 1] = msg end
end

local function close()
    if not ChatUI.open then return end
    ChatUI.open, pressed = false, false
    SetNuiFocus(false, false)
    TriggerServerEvent('rsg-chat:server:typing', false)
    SendNUIMessage({ action = 'close' })
    -- The Escape that closes the chat must not open the pause menu.
    CreateThread(function()
        local till = GetGameTimer() + 300
        while GetGameTimer() < till do
            DisableControlAction(0, 199, true)
            DisableControlAction(0, 200, true)
            Wait(0)
        end
    end)
end

local function focus()
    if ChatUI.open and pressed then
        pressed = false
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'focus' })
    end
end

-- The page gets the keyboard when the key is released, otherwise the letter of the key ends up in the text box.
RegisterCommand('+' .. Config.OpenCommand, function()
    if not ready or ChatUI.open or IsNuiFocused() or IsPauseMenuActive() then return end
    ChatUI.open, pressed = true, true
    SendNUIMessage({ action = 'open' })
    SetTimeout(1000, focus) -- in case the release is never seen
end, false)
RegisterCommand('-' .. Config.OpenCommand, focus, false)
RegisterKeyMapping('+' .. Config.OpenCommand, L('key_open'), 'keyboard', Config.Key)

RegisterCommand(Config.ToggleCommand, function()
    if not IsNuiFocused() then ChatUI.send({ action = 'toggle' }) end
end, false)
RegisterKeyMapping(Config.ToggleCommand, L('key_toggle'), 'keyboard', Config.ToggleKey)
if Config.Commands.clear then RegisterCommand(Config.Commands.clear, function() ChatUI.send({ action = 'clear' }) end, false) end

RegisterNUICallback('loaded', function(_, cb)
    cb({})
    local ok, prefs = pcall(json.decode, GetResourceKvpString(PREFS) or '{}')
    SendNUIMessage({ action = 'setup', labels = LocaleTable(), channels = Config.Channels, defaults = Config.Defaults, prefs = ok and prefs or {},
        max = Config.MaxLength, first = Config.DefaultChannel, commands = Config.Commands })
    ready = true
    for _, m in ipairs(queue) do SendNUIMessage(m) end
    queue = {}
    ChatUI.suggestions()
    TriggerServerEvent('chat:init')
end)

RegisterNUICallback('close', function(_, cb) cb({}) close() end)
RegisterNUICallback('submit', function(data, cb)
    cb({})
    if not ChatUI.open then return end
    close()
    if type(data) ~= 'table' or type(data.text) ~= 'string' or data.text == '' then return end
    if data.text:sub(1, 1) == '/' then ExecuteCommand(data.text:sub(2))
    elseif type(data.channel) == 'string' then TriggerServerEvent('rsg-chat:server:send', data.channel, data.text) end
end)
RegisterNUICallback('typing', function(data, cb)
    cb({})
    if Config.Typing then TriggerServerEvent('rsg-chat:server:typing', ChatUI.open and type(data) == 'table' and data.on == true) end
end)
RegisterNUICallback('ignore', function(data, cb)
    cb({})
    local id = type(data) == 'table' and math.tointeger(tonumber(data.id))
    if id and Config.Commands.ignore then ExecuteCommand(('%s %d'):format(Config.Commands.ignore, id)) end
end)
RegisterNUICallback('prefs', function(data, cb)
    cb({})
    if type(data) == 'table' then SetResourceKvp(PREFS, json.encode(data)) end
end)
-- A list for the command helper. The server decides who gets which.
local LISTS = { player = true, job = true, item = true }
RegisterNUICallback('choices', function(data, cb)
    local kind = type(data) == 'table' and data.kind
    cb(ChatUI.open and LISTS[kind] and Callback.await(kind) or {})
end)
RegisterNUICallback('sound', function(_, cb)
    cb({})
    PlaySoundFrontend(-1, 'Text_Arrive_Tone', 'Phone_SoundSet_Default', true)
end)

RegisterNetEvent('rsg-chat:client:access', function(data) ChatUI.send({ action = 'access', data = data }) end)

-- No chat on top of the pause menu or a black screen.
CreateThread(function()
    SetTextChatEnabled(false)
    local hidden = false
    while true do
        Wait(250)
        local h = IsPauseMenuActive() or IsScreenFadedOut()
        if h ~= hidden then
            hidden = h
            if h then close() end
            ChatUI.send({ action = 'cover', on = h })
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and ChatUI.open then SetNuiFocus(false, false) end
end)
