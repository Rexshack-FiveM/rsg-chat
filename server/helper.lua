-- The lists the command helper lets players pick from. Names and IDs only; every command still checks what it gets.
local cache = {} -- [kind] = { at, list }
local function cached(kind, seconds, make)
    local c = cache[kind]
    if not c or os.time() - c.at >= seconds then
        local ok, list = pcall(make)
        c = { at = os.time(), list = ok and list or {} }
        cache[kind] = c
    end
    return c.list
end
local function byValue(a, b) return a.value < b.value end

local function players(characters)
    return cached(characters and 'characters' or 'players', 3, function()
        local out = {}
        for _, id in ipairs(GetPlayers()) do
            id = tonumber(id)
            local name = Chat.playerName(id)
            if characters and Chat.core:GetCitizenId(id) then name = ('%s (%s)'):format(name, Chat.characterName(id)) end
            out[#out + 1] = { value = id, label = name }
        end
        table.sort(out, byValue)
        return out
    end)
end

local function jobs()
    local out = {}
    for name, job in pairs(Chat.core:GetJobs()) do
        local grades = {}
        for grade, label in pairs(job.grades or {}) do grades[#grades + 1] = { value = tonumber(grade), label = type(label) == 'table' and (label.label or label.name) or label } end
        table.sort(grades, byValue)
        out[#out + 1] = { value = name, label = job.label, grades = grades }
    end
    table.sort(out, byValue)
    return out
end

local function items()
    if GetResourceState('rsg-inventory') ~= 'started' then return {} end
    local out = {}
    for name, item in pairs(exports['rsg-inventory']:Items()) do out[#out + 1] = { value = name, label = item.label } end
    table.sort(out, byValue)
    return out
end

-- Account names only, the same ones the OOC channels show. Staff also see the character.
Callback.register('player', function(src)
    if Chat.isStaff(src) then return players(true) end
    return Config.HelperPlayers == 'all' and players(false)
end)
Callback.register('job', function(src) return Chat.isStaff(src) and cached('job', 60, jobs) end)
Callback.register('item', function(src) return Chat.isStaff(src) and cached('item', 60, items) end)
