# Changelog

Versions follow [semantic versioning](https://semver.org).

## Unreleased

### Added

- `khl_streak_max`: the most health that `khl_streak` can add to one kill, no limit by default. An existing config does not get it by itself, add the line by hand.

## 1.0.0 - 2026-12-24

First release.

### Added

- Players get health for killing enemies: `khl_health` for an ordinary kill, `khl_health_head` for a shot in the head, `khl_health_knife` for a knife and `khl_health_grenade` for a grenade.
- `khl_max_health`: health is not raised above this limit, and a player who already has more keeps it.
- A text on the screen shows how much health the player got. `khl_hud` turns it off, `khl_hud_color`, `khl_hud_position` and `khl_hud_time` change its look.
- `khl_access` limits it to players with certain flags, `t` by default. `khl_start_round` leaves out the first rounds.
- `khl_streak`: more health for every further kill in one life, off by default.
- For developers: `khl_heal_pre` and `khl_heal_post`, see `killheal.inc`.
