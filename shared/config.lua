Config = {}
Config.AutoDatabase = true      -- false: import sql/rsg-chat.sql yourself
Config.StaffAces = { 'rsg.admin', 'rsg.mod' } -- staff chat, reports, mutes

Config.Key = 'T'                -- default key, players can rebind it
Config.OpenCommand = 'rsgchat'  -- the command behind the key. A new default key only reaches everybody with a new name here
Config.ToggleCommand = 'chattoggle' -- when active / always / hidden. No key by default (the native chat used L)
Config.ToggleKey = ''

Config.MaxLength = 250          -- characters in one message
Config.DefaultChannel = 'say'   -- where plain text goes until the player picks another channel

-- The channels. Remove a line to remove a channel.
--   command, alias  what players type
--   range           metres; without it everybody gets the message
--   to              'job' (same worked job), 'department' (Config.Department) or 'staff' instead of everybody
--   name            'character' or 'player' (the name of the player's account)
--   style           'say' (Name: text), 'me' (* Name text) or 'do' (* text (Name))
--   pick            players can choose it next to the text box
--   dead            can be used while down
--   bubble          also shown above the head
--   group           the tab it is in: local, ooc, work, staff
--   cooldown        seconds between two messages in this channel
--   ignore          /ignore hides it. Roleplay channels are never hidden by /ignore
Config.Channels = {
    { id = 'say', command = 'say', range = 20.0, name = 'character', style = 'say', pick = true, group = 'local', color = '#ffffff' },
    { id = 'whisper', command = 'w', alias = 'whisper', range = 3.0, name = 'character', style = 'say', group = 'local', color = '#9aa3b2' },
    { id = 'shout', command = 's', alias = 'shout', range = 45.0, name = 'character', style = 'say', group = 'local', color = '#fbbf24' },
    { id = 'me', command = 'me', range = 20.0, name = 'character', style = 'me', bubble = true, dead = true, group = 'local', color = '#c4b5fd' },
    { id = 'do', command = 'do', range = 20.0, name = 'character', style = 'do', bubble = true, dead = true, group = 'local', color = '#67e8f9' },
    { id = 'try', command = 'try', range = 20.0, name = 'character', style = 'me', bubble = true, roll = true, group = 'local', color = '#c4b5fd', cooldown = 3 },
    { id = 'looc', command = 'looc', alias = 'b', range = 20.0, name = 'player', style = 'say', pick = true, dead = true, ignore = true, group = 'ooc', color = '#93c5fd' },
    { id = 'ooc', command = 'ooc', name = 'player', style = 'say', pick = true, dead = true, ignore = true, group = 'ooc', color = '#60a5fa', cooldown = 5 },
    { id = 'job', command = 'j', alias = 'job', to = 'job', name = 'character', style = 'say', pick = true, group = 'work', color = '#2dd4bf' },
    { id = 'dept', command = 'dep', to = 'department', name = 'character', style = 'say', pick = true, group = 'work', color = '#f9a8d4' },
    { id = 'ad', command = 'ad', name = 'character', style = 'say', ignore = true, price = 100, group = 'ooc', color = '#fde047', cooldown = 120 },
    { id = 'staff', command = 'staff', alias = 'a', to = 'staff', name = 'player', style = 'say', pick = true, dead = true, group = 'staff', color = '#fb923c' },
}
Config.Department = { 'police', 'ambulance', 'fire' } -- jobs that share the 'dept' channel
Config.NoJobChat = { 'unemployed' }           -- jobs without a job channel

-- Commands without a channel (false removes one)
Config.Commands = {
    pm = 'pm', reply = 'r', ignore = 'ignore', report = 'report', clear = 'clearmychat', -- the game has its own 'clear'
    mute = 'chatmute', unmute = 'chatunmute', clearAll = 'clearchat', -- staff
}
Config.ReportCooldown = 60      -- seconds

Config.Spam = {
    Gap = 700,                  -- ms between two messages
    Count = 6, Seconds = 10,    -- at most Count messages in Seconds
    Repeat = 2, RepeatSeconds = 30, -- the same text at most Repeat times
    Strikes = 6, MuteMinutes = 5, -- refused this often within a minute: muted by itself (Strikes = 0 turns it off)
}
Config.BlockLinks = true        -- web addresses and Discord invites, except from staff
Config.Words = {}               -- words that are not allowed, in lower case: { 'word', 'another' }
Config.WordAction = 'mask'      -- 'mask' (***) or 'block'

Config.Typing = true            -- dots above the head of somebody who is typing a local message
Config.BubbleTime = 7000        -- ms a /me, /do or /try stays above the head
Config.ShowJoins = 'staff'      -- players joining and leaving: 'all', 'staff' or false
Config.HideSuggestions = { '^[%+%-_]', '^hotbar%d', '^rsgchat$' } -- commands that are not suggested (Lua patterns)

-- The command helper. The arguments of the framework's commands are in shared/commands.lua.
Config.HelperPlayers = 'all'    -- who can pick a player from a list of names: 'all' (account names) or 'staff'. Others type the ID

-- What new players start with. Players change it with the cog in the chat.
Config.Defaults = {
    visibility = 'active',      -- 'active' (fades out), 'always' or 'hidden'
    position = 'tl',            -- tl, ml, bl (above the map) or tr
    width = 30, height = 24,    -- percent of the screen
    font = 14, opacity = 55, fade = 8, -- pixels, percent, seconds
    time = false, sound = true,
}

-- Discord log (rsg-core channel 'chat'). Private messages, job and staff chat are never logged.
Config.LogReport = true
Config.LogMute = true
Config.LogClear = true
Config.LogAd = true
Config.LogOoc = false
