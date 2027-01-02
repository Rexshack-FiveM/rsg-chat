# rsg-chat documentation

> **For FiveM for GTA V Enhanced only.**

## Overview
The page only sends text and a channel. The server decides who may write, checks the text, finds who receives it from the positions it knows itself, and sends it. Commands typed in the chat run as normal commands.

## Requirements
rsg-core (2.17.2 for the Discord channel) and oxmysql. Optional: rsg-economy (price and tax of adverts).

## Channels
`Config.Channels` holds them all; the fields are explained above the list. Remove a line to remove a channel, or change `range`, `cooldown`, `color`, `command` and so on. A new channel also needs the texts `ch_<id>` and `cmd_<id>` in the locale files.

| Channel | Who receives it | Name shown |
|---|---|---|
| say, whisper, shout, me, do, try | Players within the range, in the same routing bucket | Character |
| looc | Within 20 m | Account |
| ooc, ad | Everybody | Account; ad: character |
| job | Everybody working the same job (`Config.NoJobChat` has none) | Character |
| dept | Everybody working a job in `Config.Department` | Character and job |
| staff | Staff | Account |

Being down blocks channels without `dead = true`. `/ignore` lasts until one of the two leaves and never hides roleplay channels.

## Checks on every message
Length (`MaxLength`), speed and repeats (`Spam`), links (`BlockLinks`), words (`Words`, `WordAction`), mutes and a loaded character. A player refused `Spam.Strikes` times within a minute is muted for `Spam.MuteMinutes`. Staff may send links, are never muted by themselves, and do not wait for a channel cooldown.

## Configuration
`shared/config.lua`:
| Option | Purpose |
|---|---|
| `StaffAces`, `AutoDatabase` | Staff permissions, table on start |
| `Key`, `OpenCommand`, `ToggleCommand`, `ToggleKey` | Keys. Players keep the key they had for a command, so a new default key needs a new command name |
| `DefaultChannel`, `Channels`, `Department`, `NoJobChat`, `Commands` | Channels and command names |
| `Spam`, `BlockLinks`, `Words`, `WordAction`, `ReportCooldown` | Checks |
| `Typing`, `BubbleTime` | Dots and text above heads |
| `ShowJoins` | Joining and leaving: `'all'`, `'staff'` or `false` |
| `HideSuggestions` | Commands that are not suggested |
| `HelperPlayers` | Who can pick a player from a list of account names: `'all'` or `'staff'`. Staff also see character names |
| `Defaults` | What new players start with. Their own choice is kept on their computer |
| `Log...` | Discord log switches |

## For other resources
rsg-chat provides `chat`, so `exports.chat`, `dependency 'chat'` and these keep working:

| Side | What |
|---|---|
| Client events | `chat:addMessage`, `chatMessage`, `chat:addSuggestion`, `chat:addSuggestions`, `chat:removeSuggestion`, `chat:addTemplate`, `chat:addMode`, `chat:removeMode`, `chat:clear` |
| Client exports | `addMessage`, `addSuggestion` |
| Server events | `chat:init` (a player's chat has loaded), `chatMessage (src, author, text)`, which can be cancelled |
| Server exports | `addMessage`, `registerMessageHook`, `registerMode` |

```lua
TriggerClientEvent('chat:addMessage', src, { color = { 255, 120, 0 }, args = { 'Server', 'Restart in ^110^7 minutes' } })
TriggerEvent('chat:addSuggestion', '/mycommand', 'What it does', { { name = 'id', help = 'player ID' } })
```

### Describing a command
The helper prompts for the arguments of any command that has a suggestion. The fields of the native chat (`name`, `help`) are enough; these are extra, and the native chat ignores them:

| Field of an argument | Meaning |
|---|---|
| `optional` | `true`: can be left out. `false`: required, the chat warns when it is missing. Not set: nothing is said |
| `type` | `'player'`, `'job'`, `'grade'` (of the job typed before it), `'item'`: pick from a list. `'number'`: checked. `'word'`. `'text'`: the rest of the line |
| `options` | A list to pick from: `{ 'on', 'off' }` or `{ { value = 'on', label = 'Turn it on' } }` |

```lua
TriggerEvent('chat:addSuggestion', '/fine', 'Fine a player', {
    { name = 'id', help = 'who', type = 'player', optional = false },
    { name = 'amount', help = 'in dollars', type = 'number', optional = false },
    { name = 'reason', help = '', type = 'text', optional = true },
})
```

`shared/commands.lua` describes the commands of the framework that do not do this themselves. The format is explained at the top of the file. What a resource sends goes first, and the list only fills in what is missing. A command renamed in the config of its resource has to be renamed in this list too. The fixed options there (weather types, reputation types and so on) follow the default configs. Commands with `staff = true` are only suggested to staff.

Lists come from the server (`server/helper.lua`): players for everybody (`HelperPlayers`), jobs and items for staff only. The helper only helps with typing; every command still checks its own arguments and permissions.

Differences from the native chat:
- Templates are rebuilt from a list of safe tags and attributes. Scripts, `onclick`, `position` and `url()` in a style are left out; pictures must be `https://`, `nui://` or `data:`.
- Chat themes (`chat_theme`) are not used.
- An unknown command shows a message instead of being sent to everybody as text.
- `chatMessage` is not called for private messages and reports, so other resources do not see those.
- Players joining and leaving are only shown to staff (`ShowJoins`). `chat_showJoins` and `chat_showQuits` are not used.
- The native chat used **L** to show or hide the chat. rsg-chat has no key for it.

New server exports:
```lua
exports['rsg-chat']:SystemMessage(src, 'text')   -- -1 for everybody
exports['rsg-chat']:Mute(src, 10, 'reason')      -- minutes, 0 is permanent
exports['rsg-chat']:Unmute(src)
exports['rsg-chat']:IsMuted(src)
```
Server event after a channel message was sent: `rsg-chat:server:message (src, channel, text)`.

## The native chat
The server has a chat of its own. `set resources_useSystemChat false` in server.cfg keeps it out of the list of resources. If something still starts it, rsg-chat stops it 10 seconds after its own start, but only when server.cfg has `add_ace resource.rsg-chat command.stop allow` (this lets rsg-chat use the console command `stop`). Without that line it writes to the console where the native chat runs from and what the setting is.

## Database
`rsg_chat_mutes`: muted licenses with reason, staff name and end time. Messages are not stored.

## Security
- Text from players is only ever shown as text, never as page code.
- Only this resource's own page may send messages or run commands (`nui_callback_strict_mode`).
- Staff commands check the permission on the server.

## Economy
Adverts use the service multiplier and tax. Ledger reason `service:chat_ad`. Cash is used first, then the bank.

## Discord log
Channel `chat` (`set rsg_webhook_chat`).
| Event | Switch | Default |
|---|---|---|
| `report` | `LogReport` | on |
| `mute`, `unmute` | `LogMute` | on |
| `clear` | `LogClear` | on |
| `ad` | `LogAd` | on |
| `ooc` | `LogOoc` | off |

## Check in game
None of this has been confirmed in the game yet.
- T opens the chat, the letter does not end up in the text box, and Esc does not open the pause menu.
- Text and dots above heads sit at the right height, on foot and in cars.
- The sound for a private message.
- The command helper: the lists of players, jobs and items, and that it does not cover the map.
- Whether the chat covers other parts of the screen.
- Push-to-talk does not work while the text box is open, because the keyboard is used for typing.

## 1.1.2
Each `/report` also fires the server-only event `rsg-chat:server:report (src, text)`; rsg-admin 1.9.0 keeps the reports in its Reports tab.

## 1.1.6
The command helper knows `/gang`, `/g` and `/gangadmin` of rsg-gangs, which also adds the chat mode `gang` through `registerMode`.

## 1.1.7
The command helper knows `/gangwarrant` of rsg-gangs.

## 1.1.8
The command helper knows `/cctvadmin` of rsg-cctv.

## 1.1.9
The command helper knows `/kortzheist` of rsg-kortzheist.

## 1.2.0
The fire department (rsg-firefighter) shares the `dept` channel with police and ambulance, and `/firetest` is in the command suggestions for staff.

## 1.2.1
The command helper knows `/getaway` of rsg-getaway.

## 1.2.2
The command helper knows `/paperround` of rsg-newspaper.

## 1.2.22: kitchen command
The command helper knows `/kitchen` of rsg-cooking.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

## 1.2.3: car wash commands
The command helper knows `/washleave`, `/washwarrant` and, for staff, `/carwash` of rsg-carwash.

## 1.2.4: weed shop commands
The command helper knows `/shopleave`, `/shopwarrant` and, for staff, `/weedshop` of rsg-weedshop.

## 1.2.5: helicopter tours commands
The command helper knows `/toursleave` and, for staff, `/helitours` of rsg-helitours.

## 1.2.6: armoured van and medicine courier commands
The command helper knows `/vanrun` of rsg-armouredvan and `/medrun` of rsg-medcourier, both for staff.

## 1.2.7: weapon smuggling command
The command helper knows `/smuggling` of rsg-smuggling, for staff.

## 1.2.8: puzzle command
The command helper knows `/puzzle` of rsg-puzzles, for staff.

## 1.2.9: race commands
The command helper knows `/races` and `/leaverace` of rsg-races, and `/raceadmin` for staff.

## 1.2.10: ANPR commands
The command helper knows `/anpr` of rsg-anpr, and `/anpradmin` for staff.

## 1.2.11: car meet commands
The command helper knows `/carmeet` and `/meetleave` of rsg-carmeet, and `/carmeetadmin` for staff.

## 1.2.12: brightness command
The command helper knows `/sirenbrightness` of rsg-sirens, for staff.

## 1.2.13: item file commands
The command helper knows `/exportitems` and `/importitems` of rsg-inventory, for staff.

## 1.2.14: darts command
The command helper knows `/leavedarts` of rsg-darts.

## 1.2.15: golf command
The command helper knows `/leavegolf` of rsg-golf.

## 1.2.16: PVP command
The command helper knows `/pvp` of rsg-core, for staff.

## 1.2.17: storage commands
The command helper knows `/storage` of rsg-storage, and `/storageadmin` for staff.

## 1.2.18: shooting range commands
The command helper knows `/leaverange` of rsg-range, and `/rangetest` for staff.

## 1.2.19: gizmo commands
The command helper knows `/gizmotest` and `/gizmotestgroup` of rsg-gizmo, for staff.

## 1.2.20: arcade commands
The command helper knows `/arcadeleave` and, for staff, `/arcade` of rsg-arcade.

## 1.2.21: outdoor weed command
The command helper knows `/outdoorweed` of rsg-outdoorweed, for staff.

## 1.2.23: ATM robbery command
The command helper knows `/atmrobbery` of rsg-atmrobbery, for staff.

## 1.2.24: bounty hunting command
The command helper knows `/bountytest` of rsg-bounty, for staff.
