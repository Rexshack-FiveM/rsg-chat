-- /me, /do and /try above the head, and the dots of somebody who is typing. Drawn by the page; this only says where.
local bubbles, typing, running, nextId = {}, {}, false, 0
local MAX = 25.0

local function headOf(src, me)
    local player = GetPlayerFromServerId(src)
    if player == -1 or not NetworkIsPlayerActive(player) then return end
    local ped = GetPlayerPed(player)
    if ped == 0 or not DoesEntityExist(ped) or not IsEntityVisible(ped) then return end
    if ped ~= me and not HasEntityClearLosToEntity(me, ped, 17) then return end
    return GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0)
end

local function run()
    if running then return end
    running = true
    CreateThread(function()
        local shown = false
        while next(bubbles) or next(typing) do
            local now, me, list, stack = GetGameTimer(), PlayerPedId(), {}, {}
            local pos = GetEntityCoords(me)
            local function place(src, id, text, color)
                local head = headOf(src, me)
                local far = head and #(head - pos)
                if not head or far > MAX then return end
                local on, x, y = GetScreenCoordFromWorldCoord(head.x, head.y, head.z + 0.35)
                if not on then return end
                stack[src] = (stack[src] or -1) + 1
                list[#list + 1] = { id = id, x = x, y = y, row = stack[src], far = far / MAX, text = text, color = color }
            end
            for i = #bubbles, 1, -1 do
                local b = bubbles[i]
                if now > b.till then table.remove(bubbles, i) else place(b.src, b.id, b.text, b.color) end
            end
            for src, till in pairs(typing) do
                if now > till then typing[src] = nil else place(src, 't' .. src) end
            end
            if #list > 0 or shown then ChatUI.send({ action = 'bubbles', list = list }) end
            shown = #list > 0
            Wait(shown and 0 or 100) -- nobody in view: look again a little later
        end
        if shown then ChatUI.send({ action = 'bubbles', list = {} }) end
        running = false
    end)
end

RegisterNetEvent('rsg-chat:client:bubble', function(src, text, color)
    nextId = nextId + 1
    bubbles[#bubbles + 1] = { id = 'b' .. nextId, src = src, text = text, color = color, till = GetGameTimer() + Config.BubbleTime }
    local count = 0
    for i = #bubbles, 1, -1 do -- three for each player
        if bubbles[i].src == src then
            count = count + 1
            if count > 3 then table.remove(bubbles, i) end
        end
    end
    run()
end)

RegisterNetEvent('rsg-chat:client:typing', function(src, on)
    typing[src] = on and GetGameTimer() + 60000 or nil
    if on then run() end
end)
