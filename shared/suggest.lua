-- Commands that are not suggested: the ones from the config, and the staff commands of this resource (client/compat.lua adds those for staff).
local staff = {}
for _, c in ipairs(Config.Channels) do
    if c.to == 'staff' then for _, name in ipairs({ c.command, c.alias }) do staff[name] = true end end
end
for _, key in ipairs({ 'mute', 'unmute', 'clearAll' }) do if Config.Commands[key] then staff[Config.Commands[key]] = true end end

function HiddenCommand(name)
    if staff[name] then return true end
    for _, pattern in ipairs(Config.HideSuggestions) do if name:find(pattern) then return true end end
    return false
end
