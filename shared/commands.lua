-- What the command helper knows about the commands of the framework: the arguments of each command, in order.
--   'item'                  a required argument, 'item?' one that can be left out
--   { 'option', 'a', 'b' }  an argument with a fixed list to pick from
--   staff = true            only suggested to staff (the command itself always checks the permission again)
--   help = 'do_x'           another text than do_<command>
-- The name of an argument is the text arg_<name> in the locale files, its explanation help_<name>, the command's own text do_<command>.
-- A resource that describes its own command with chat:addSuggestion goes before this list. Did you rename a command? Rename it here too.
local where = { 'traffic', 'parked', 'pedestrians', 'scenario', 'animals', 'all', 'reset' }
local tracks = { 'citizen', 'business', 'street', 'law' }
local function pick(name, list, more)
    local t = { name }
    for _, v in ipairs(list) do t[#t + 1] = v end
    t[#t + 1] = more
    return t
end

Config.CommandHelp = {
    -- rsg-core
    givemoney = { 'player', { 'account', 'cash', 'bank' }, 'amount' },
    setjob = { 'player', 'job', 'grade?' },
    addjob = { 'player', 'job', 'grade?' },
    removejob = { 'player', 'job' },
    revive = { 'player?' },
    kill = { 'player?' },
    notify = { { 'player', 'all' }, { 'option?', 'info', 'success', 'warn', 'error' }, 'text' },
    density = { pick('option?', where), 'percent?' },
    pvp = { { 'option?', 'on', 'off' } },
    webhooktest = { staff = true, 'channel?' },
    -- rsg-inventory
    giveitem = { 'player', 'item', 'amount?' },
    removeitem = { 'player', 'item', 'amount?' },
    clearinv = { 'player' }, viewinv = { 'player' }, takeinv = { 'player' }, returninv = { 'player' },
    createitem = { 'code', 'weight', 'stack', 'label' },
    itemset = { 'code', 'json' },
    deleteitem = { 'item' },
    exportitems = { 'file?' },
    importitems = { 'file', { 'option?', 'preview', 'new', 'all' } },
    -- rsg-character, rsg-admin, rsg-screenshot, rsg-voice, rsg-anticheat, rsg-police, rsg-jobcentre
    pedmenu = { 'player?' },
    tp = { staff = true, 'x', 'y', 'z' },
    screenshot = { staff = true, 'player' },
    voicemute = { 'player' },
    radio = { 'frequency' },
    acclear = { staff = true, 'player' },
    unjail = { staff = true, 'player' },
    jobreport = { staff = true, { 'option', 'now' } },
    -- rsg-weather
    weather = { staff = true, { 'weather?', 'EXTRASUNNY', 'CLEAR', 'CLOUDS', 'SMOG', 'FOGGY', 'OVERCAST', 'RAIN', 'THUNDER', 'CLEARING', 'NEUTRAL', 'SNOW', 'BLIZZARD', 'SNOWLIGHT', 'XMAS', 'HALLOWEEN' } },
    time = { staff = true, 'hour?', 'minute?' },
    -- rsg-reputation
    commend = { 'player' },
    repadd = { staff = true, 'player', pick('track', tracks), 'change' },
    repset = { staff = true, 'player', pick('track', tracks), 'points' },
    represet = { staff = true, 'player', pick('track?', tracks, 'all') },
    repcheck = { staff = true, 'player' },
    -- rsg-casino, rsg-dealership, rsg-business, rsg-doorlock, rsg-nightclubs
    casinofunds = { staff = true, { 'option?', 'add', 'remove', 'set' }, 'amount?' },
    dealerfunds = { staff = true, 'change?' },
    importcar = { staff = true, 'model', 'amount?', 'minutes?' },
    businessrelease = { staff = true, 'business?' },
    businesstrouble = { staff = true, help = 'do_test', 'business', { 'option', 'robbery', 'attack' } },
    doorlock = { staff = true, { 'option?', 'check' } },
    djstop = { staff = true, { 'option?', 'all' } },
    dance = { 'player?' },
    clubrelease = { staff = true, { 'option?', 'mesa', 'missionrow', 'strawberry', 'vinewoodwest', 'cypress', 'delperro', 'airport', 'elysian', 'downtown', 'vespucci' } },
    clubleave = {},
    plantleave = {},
    warehouseleave = {},
    washleave = {},
    washwarrant = {},
    shopleave = {},
    toursleave = {},
    arcadeleave = {},
    shopwarrant = {},
    g = { 'text' },
    gangwarrant = { 'tag?' },
    gangadmin = { staff = true, { 'option', 'list', 'end', 'zone', 'influence', 'stop' }, 'text?' },
    traceserial = { 'serial' },
    -- staff tests of jobs and crimes
    policetest = { staff = true, help = 'do_test', { 'option?', 'suspect', 'pursuit', 'gang', 'drugs' } },
    firetest = { staff = true, help = 'do_test', { 'option?', 'car', 'house', 'bin', 'spill', 'gas', 'cat' } },
    paperround = { staff = true, help = 'do_test', { 'place', 'davis', 'burro', 'mirror', 'vespucci', 'rockford', 'richman', 'vinewood' } },
    vanrun = { staff = true, help = 'do_test', { 'place', 'ambush' } },
    medrun = { staff = true, help = 'do_test', 'place' },
    bountytest = { staff = true, help = 'do_test', { 'option', 'petty', 'wanted', 'dangerous' }, 'place?' },
    cartheft = { staff = true, help = 'do_test', 'car', 'place?' },
    getaway = { staff = true, help = 'do_test', { 'option', 'quiet', 'busy', 'hot' }, 'place?' },
    races = { help = 'do_races' },
    anpr = { help = 'do_anpr' },
    leaverace = { help = 'do_leaverace' },
    leavedarts = { help = 'do_leavedarts' },
    leavegolf = { help = 'do_leavegolf' },
    leaverange = { help = 'do_leaverange' },
    gizmotest = { staff = true, help = 'do_test', 'text?' },
    gizmotestgroup = { staff = true, help = 'do_test' },
    rangetest = { staff = true, help = 'do_test', { 'option', 'pass', 'reset' } },
    storage = { help = 'do_storage' },
    storageadmin = { staff = true, help = 'do_test', { 'option', 'due', 'auction', 'end', 'expire', 'release' }, 'unit' },
    carmeet = { help = 'do_carmeet' },
    meetleave = { help = 'do_meetleave' },
    carmeetadmin = { staff = true, help = 'do_test', { 'option', 'round', 'race', 'dash', 'stop', 'join', 'points', 'clear' }, 'number?' },
    raceadmin = { staff = true, help = 'do_test', { 'option', 'start', 'stop', 'clear' }, 'place?' },
    smuggling = { staff = true, help = 'do_test', { 'option', 'pistols', 'smgs', 'rifles', 'buyer' }, 'place?' },
    chopshop = { staff = true, help = 'do_test', 'model?' },
    weaponplant = { staff = true, help = 'do_test', { 'option', 'fill', 'supplies', 'release' } },
    importexport = { staff = true, help = 'do_test', { 'option', 'fill', 'courier', 'release' } },
    carwash = { staff = true, help = 'do_test', { 'option', 'ready', 'heat', 'job', 'release' }, 'text?' },
    weedshop = { staff = true, help = 'do_test', { 'option', 'stock', 'heat', 'round', 'release' }, 'text?' },
    helitours = { staff = true, help = 'do_test', { 'option', 'fuel', 'name', 'tour', 'release' }, 'text?' },
    arcade = { staff = true, help = 'do_test', { 'option', 'toys', 'break', 'popular', 'release' }, 'text?' },
    casinoheist = { staff = true, help = 'do_test', { 'option', 'quiet', 'loud', 'stop' } },
    kortzheist = { staff = true, help = 'do_test', { 'option', 'staff', 'sewer', 'bay', 'stop', 'spot' }, 'place?' },
    jewelheist = { staff = true, help = 'do_test', { 'option?', 'gas' } },
    paletoheist = { staff = true, help = 'do_test', { 'option?', 'open' } },
    puzzle = { staff = true, help = 'do_test', { 'option', 'circuit', 'password' }, { 'option?', 'easy', 'normal', 'hard' } },
    securityvan = { staff = true, help = 'do_test', 'place' },
    stashhouse = { staff = true, help = 'do_test', 'place' },
    storerobbery = { staff = true, help = 'do_test', 'place' },
    atmrobbery = { staff = true, help = 'do_test', 'place' },
    streetdealer = { staff = true, help = 'do_test', 'place' },
    sirenbrightness = { staff = true },
    anpradmin = { staff = true, help = 'do_test', { 'option', 'add', 'delete', 'test' }, 'label?' },
    cctvadmin = { staff = true, help = 'do_test', { 'option', 'cam', 'box', 'repair', 'delete' }, 'place?' },
    kitchen = { { 'option?', 'reset', 'all' } },
    outdoorweed = { staff = true, help = 'do_test', { 'option', 'kit', 'grow', 'dry', 'remove', 'soil' } },
    druglab = { staff = true, help = 'do_test', { 'place', 'grow', 'supplies', 'heat', 'check' } },
    -- without arguments, only here so players do not see them
    acstrikes = { staff = true }, economy = { staff = true }, freezetime = { staff = true }, freezeweather = { staff = true }, blackout = { staff = true },
    garbageadmin = { staff = true }, bankcreator = { staff = true }, dj = { staff = true },
}

-- What the page needs to know about an argument.
local KIND = { player = 'player', item = 'item', job = 'job', grade = 'grade', text = 'text', reason = 'text', label = 'text', json = 'text' }
for _, n in ipairs({ 'amount', 'weight', 'stack', 'hour', 'minute', 'percent', 'points', 'frequency', 'change', 'minutes', 'car', 'mute' }) do KIND[n] = 'number' end
local NAME = { player = 'p_id', text = 'p_text', reason = 'p_reason', mute = 'p_minutes', x = 'x', y = 'y', z = 'z' }

local function text(key) -- '' when there is no such text
    local t = L(key)
    return t ~= key and t or ''
end

function CommandParam(arg)
    local options
    if type(arg) == 'table' then options = { table.unpack(arg, 2) } arg = arg[1] end
    local name, optional = arg:gsub('%?$', '')
    return { name = L(NAME[name] or 'arg_' .. name), help = text('help_' .. name), optional = optional == 1, type = KIND[name] or 'word', options = options }
end

-- The suggestion of a command in the list above.
function CommandInfo(name)
    local e = Config.CommandHelp[name]
    local params = {}
    for i, arg in ipairs(e) do params[i] = CommandParam(arg) end
    return { name = '/' .. name, help = text(e.help or 'do_' .. name), params = params, base = true }
end
