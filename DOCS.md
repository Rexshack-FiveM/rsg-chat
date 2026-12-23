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
- Whether the chat covers other parts of the screen.
- Push-to-talk does not work while the text box is open, because the keyboard is used for typing.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store
