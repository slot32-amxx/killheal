# Changelog

Versions follow [semantic versioning](https://semver.org).

## 1.2.0 - 2027-01-02

### Added

- Texts and languages of your own in `data/lang/killheal_custom.txt`. They are used instead of the official ones, and updates do not touch the file. See [Own texts and languages](https://slot32-amxx.github.io/settings/).

## 1.1.0 - 2027-01-02

### Upgrading

- An existing `configs/plugins/killheal.cfg` is not changed. It still has `khl_access "t"`, so only players with this flag get health. To give it to everyone, write `khl_access ""` there and change the map.
- If you have deleted the line `khl_access` from the config, everyone gets health after the update. To keep the limit, add `khl_access "t"`.

### Added

- `khl_streak_max`: the most health that `khl_streak` can add to one kill, no limit by default. An existing config does not get it by itself, add the line by hand.

### Changed

- Everyone gets health by default, bots too: `khl_access` is empty.

### Fixed

- A setting on the first line of `configs/slot32.ini` works when Notepad has saved the file as UTF-8 with BOM.

## 1.0.0 - 2026-12-24

First release.

### Added

- Players get health for killing enemies: `khl_health` for an ordinary kill, `khl_health_head` for a shot in the head, `khl_health_knife` for a knife and `khl_health_grenade` for a grenade.
- `khl_max_health`: health is not raised above this limit, and a player who already has more keeps it.
- A text on the screen shows how much health the player got. `khl_hud` turns it off, `khl_hud_color`, `khl_hud_position` and `khl_hud_time` change its look.
- `khl_access` limits it to players with certain flags, `t` by default. `khl_start_round` leaves out the first rounds.
- `khl_streak`: more health for every further kill in one life, off by default.
- For developers: `khl_heal_pre` and `khl_heal_post`, see `killheal.inc`.
