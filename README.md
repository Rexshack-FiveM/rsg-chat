# rsg-chat

> **For FiveM for GTA V Enhanced only.** Not tested on a live server.

Replaces the native chat with one made for roleplay: local talking, actions, OOC, job channels, private messages, reports and moderation. Resources made for the native chat keep working without changes.

## For players
Press **T** to write, **Enter** to send, **Esc** to close. **Tab** switches the channel, or finishes a command that starts with `/`. **Up** and **Down** bring back what you sent before, or choose from the list when one is shown.

| Command | What it does |
|---|---|
| plain text, `/say` | Talk to people within 20 m |
| `/w`, `/s` | Whisper (3 m), shout (45 m) |
| `/me`, `/do` | What your character does, or what the situation is. Also shown above your head |
| `/try` | Try something: chance decides whether it works |
| `/looc` or `/b`, `/ooc` | Out of character: people nearby, everybody |
| `/j`, `/dep` | Everybody working your job; police, ambulance and fire department together |
| `/ad` | Advert to everybody, $100 before tax |
| `/pm [id] [text]`, `/r [text]` | Private message, and answer the last one |
| `/ignore [id]` | Hide the OOC, adverts and private messages of a player |
| `/report [text]` | Ask staff for help |
| `/clearmychat`, `/chattoggle` | Empty your chat; show it when active, always, or only while typing |

- Click a name for a private message, a mention, ignore or copy. `@id` or `@firstname` in a message marks it for that player.
- The cog changes place, size, text size, background, fading, times, sound and which channels you see.
- Dots above a head mean that player is typing.

### Help with commands
Type a command and a space, and the chat shows each argument in turn: what it is, and whether it can be left out. Players, jobs, grades, items and fixed options can be picked from a list with **Up**, **Down** and **Tab**, or with the mouse. Typing part of a name searches the list. A word that cannot be right gets a `!`. When something required is missing, the first Enter says what, and a second Enter sends the command anyway.

The commands of the `rsg-` resources are described in `shared/commands.lua`. Lists of jobs and items are only for staff.

## For staff
`/staff` or `/a` (staff chat), `/chatmute [id] [minutes] [reason]` (0 minutes is permanent), `/chatunmute [id]`, `/clearchat`. Permission: `rsg.admin` or `rsg.mod`. Mutes are saved, so leaving the server does not end them. Muted players can still use `/report`.

## Install
1. Requires oxmysql and rsg-core (2.17.2 adds the Discord channel).
2. In server.cfg, **replace `ensure chat` with `ensure rsg-chat`** and put it after rsg-core. Also set `set resources_useSystemChat false`, and add `add_ace resource.rsg-chat command.stop allow` above the ensure line. Then restart the whole server. With that permission rsg-chat stops the native chat when something else starts it, about 10 seconds after the start.
3. The table is created on the first start. To do it yourself, import `sql/rsg-chat.sql` and set `Config.AutoDatabase = false`.

Settings: `shared/config.lua`. Language: `setr rsg_locale "en"` (en, de, el, es, fr, ja, nl, pl, pt-br, ro).

See DOCS.md for details.

## Discord log
Uses the shared webhook system of rsg-core, channel `chat`. Set `set rsg_webhook_chat "https://discord.com/api/webhooks/..."` (or the default `set rsg_webhook`) in server.cfg. Nothing is sent until a webhook is set.
Logged: reports (`Config.LogReport`), mutes (`Config.LogMute`), clearing the chat (`Config.LogClear`), adverts (`Config.LogAd`) and, off by default, OOC (`Config.LogOoc`). Private messages, job chat and staff chat are never logged.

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

## 1.2.20: arcade commands
The command helper knows `/arcadeleave` and, for staff, `/arcade` of rsg-arcade.

## 1.2.21: outdoor weed command
The command helper knows `/outdoorweed` of rsg-outdoorweed, for staff.

## 1.2.23: ATM robbery command
The command helper knows `/atmrobbery` of rsg-atmrobbery, for staff.

## 1.2.24: bounty hunting command
The command helper knows `/bountytest` of rsg-bounty, for staff.

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3).
