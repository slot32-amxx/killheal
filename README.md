# KillHeal

[![Download](https://img.shields.io/github/v/release/slot32-amxx/killheal?label=download&color=ffb000)](https://github.com/slot32-amxx/killheal/releases/latest)
[![AMX Mod X](https://img.shields.io/badge/AMX%20Mod%20X-1.9%20%7C%201.10-555)](#requirements)
[![Translations](https://img.shields.io/endpoint?url=https%3A%2F%2Fslot32-amxx.github.io%2Fkillheal%2Ftranslations.json)](addons/amxmodx/data/lang/killheal.txt)
[![Build](https://github.com/slot32-amxx/killheal/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/slot32-amxx/killheal/actions/workflows/build.yml)
[![Downloads](https://img.shields.io/github/downloads/slot32-amxx/killheal/total?label=downloads&color=555)](https://github.com/slot32-amxx/killheal/releases)

AMX Mod X plugin for Counter-Strike 1.6 that gives players health for killing enemies, also known as vampire. The amount depends on the kind of kill. Built on ReAPI.

## Features

- Different amounts for an ordinary kill, a shot in the head, a knife and a grenade
- Health is not raised above a limit, and a player who already has more keeps it
- The player sees how much they got, the color, the place and the time of the text can be changed
- Can be limited to players with certain flags and to later rounds
- More health for several kills in one life, off by default

## Screenshots

| A shot in the head | A knife |
| --- | --- |
| ![Green text +10HP above the crosshair after a kill](.github/images/head.png) | ![Green text +30HP after a kill with a knife](.github/images/knife.png) |

## Requirements

A server on Linux or Windows with:

- [ReHLDS](https://github.com/rehlds/ReHLDS)
- [ReGameDLL_CS](https://github.com/rehlds/ReGameDLL_CS)
- [Metamod-r](https://github.com/rehlds/Metamod-R)
- [AMX Mod X](https://www.amxmodx.org/downloads-new.php) 1.9 or 1.10
- [ReAPI](https://github.com/rehlds/ReAPI) (tested with 5.29)

## Installation

1. Download `killheal-<version>.zip` from the [releases page](https://github.com/slot32-amxx/killheal/releases).
2. Extract it into the `cstrike` directory of the server.
3. Add this line to `addons/amxmodx/configs/plugins.ini`:

    ```
    killheal.amxx
    ```

4. Change the map or restart the server.

When updating, replace both `killheal.amxx` and `data/lang/killheal.txt`, and read the [changelog](CHANGELOG.md).

To try changes that are not released yet, take the [development build](https://github.com/slot32-amxx/killheal/releases/tag/dev). It is for testing, not for a normal server.

## Configuration

The plugin creates `addons/amxmodx/configs/plugins/killheal.cfg` on the first start. Changes take effect after a map change.

| Cvar | Default | Description |
| --- | --- | --- |
| `khl_access` | | Flags from `users.ini` that allow to get health, for example `t`. With several flags any of them is enough. Empty or `0` for everyone |
| `khl_start_round` | `1` | Round from which players get health, `1` for always |
| `khl_health` | `5` | Health for killing an enemy, up to 255, `0` for none |
| `khl_health_head` | `10` | Health for a shot in the head, `0` for none |
| `khl_health_knife` | `30` | Health for a kill with a knife, also in the head, `0` for none |
| `khl_health_grenade` | `15` | Health for a kill with a grenade, `0` for none |
| `khl_max_health` | `100` | Health is not raised above this limit, from 1 to 255 |
| `khl_streak` | `0` | How much more health every further kill in one life gives. With `2` ordinary kills give 5, 7, 9 and so on. A number from 1 to 100, `0` turns it off |
| `khl_streak_max` | `0` | The most health a streak can add to one kill, from 1 to 255. `0` for no limit |
| `khl_hud` | `1` | Show the player how much health they got, `0` for no text |
| `khl_hud_color` | `0 255 0` | Color of the text: red, green and blue from 0 to 255 |
| `khl_hud_position` | `-1.0 0.15` | Place of the text: from the left and from the top, each from `0.0` to `1.0`, or `-1.0` for the center |
| `khl_hud_time` | `1.0` | Seconds for which the text stays, from 0.1 to 10 |

An existing config is never overwritten. To get cvars added by a newer version, delete the file or add them by hand.

### Who gets health

- The killer has to be alive at the moment of the kill. If `khl_access` is set, they also need one of its flags. Bots follow the same rules as players: without `khl_access` they get health too.
- There is nothing for killing a teammate, for a suicide, for the victims of the bomb and for a grenade that kills after the death of its owner. With `mp_freeforall 1` teammates count as enemies.
- With `khl_start_round 3` the first two rounds give nothing. The game counts the rounds, and the count starts again after `sv_restart`. On a server without new rounds, for example with respawns, leave `1`: any other value would turn the plugin off for the whole map.

### How much

- With `0` a kind of kill gives nothing, whatever the other settings are.
- With `khl_streak 2` ordinary kills give 5, 7, 9 and so on. The streak ends with the death of the player, when they leave and after `sv_restart`. It goes on in the next round. Kills that gave no health count too.
- `khl_streak_max` stops this growth. With `khl_streak 2` and `khl_streak_max 10` ordinary kills give 5, 7, 9, 11, 13, 15 and then always 15, shots in the head 10, 12 and so on up to 20.
- What does not fit under `khl_max_health` is lost, with a streak too: a player with 95 health gets 5 for a shot in the head.

### The text

The number is what the player really got. Nobody sees a text with full health. While it is visible, the next kills are added to the number.

If a color or a place cannot be read, the default one is used and the mistake is written to the log.

Important events are written to the usual log of AMX Mod X. To see more details while looking for a mistake, add the word `debug` after `killheal.amxx` in `plugins.ini`.

## Shared settings

What all Slot32 plugins on the server have in common is set up once, in `addons/amxmodx/configs/slot32.ini`. The settings are [described on the website](https://slot32-amxx.github.io/settings/).

For example, `chat_tag` sets one tag in the chat for all plugins, and `console_ad = 0` turns off the line with a link to the project in the console of the players.

## For developers

The API is described in [killheal.inc](addons/amxmodx/scripting/include/killheal.inc).

| Function | Description |
| --- | --- |
| `khl_heal_pre` | Called before a player gets health, can cancel it |
| `khl_heal_post` | Called after a player has got health |

Both get the player, the victim, the kind of kill, the health and the number of kills in this life.

```pawn
#include <amxmodx>
#include <killheal>

public khl_heal_pre(const id, const iVictim, const KhlKill:iKill, const iHealth, const iStreak)
{
	// Nothing for killing a bot
	return is_user_bot(iVictim) ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}
```

## Translations

All messages are in `addons/amxmodx/data/lang/killheal.txt`. Corrections and new languages are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md#translations).

To change a text or add a language only on your server, write it to the new file `killheal_custom.txt` next to it. An update replaces `killheal.txt`, but never your file. The format is [described on the website](https://slot32-amxx.github.io/settings/).

## Building

Builds, tests and releases are automated, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE), Copyright (c) 2026 Roman Kelesidis ([belomaxorka](https://github.com/belomaxorka))
