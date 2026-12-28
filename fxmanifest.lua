fx_version 'cerulean'
game 'gta5'
name 'rsg-chat'
author 'RexShack'
version '1.2.17'
repository 'https://github.com/Rexshack-FiveM/rsg-chat'
description 'RSG chat for FiveM for GTA V Enhanced: replaces the native chat, with local and roleplay channels, private messages, reports, moderation and help with commands'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua', 'shared/suggest.lua', 'shared/commands.lua' }
client_scripts { 'client/main.lua', 'client/bubbles.lua', 'client/compat.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', '@rsg-core/shared/economy.lua', 'server/main.lua', 'server/compat.lua', 'server/private.lua', 'server/staff.lua', 'server/helper.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core', 'oxmysql' }
provide 'chat' -- resources that depend on the native chat keep working
nui_callback_strict_mode 'true' -- only this page may send chat messages and run commands
