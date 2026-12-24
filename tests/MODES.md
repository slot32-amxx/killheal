# Game modes

Where the plugin has to work and how it is checked. "Bots" means the tests that run in every pull request on Linux and Windows with AMX Mod X 1.9 and 1.10.

| Mode or state | Has to work | What happens | Checked by |
| --- | --- | --- | --- |
| Bomb, `de_` | Yes | As usual. The victims of the planted bomb give nothing: the game does not count them as kills. Dying from it ends the streak | Bots, `de_dust2`, with the damage of the bomb |
| Hostages, `cs_` | Yes | As usual, only killed players count | Bots, `cs_office` |
| VIP, `as_` | Yes | The VIP gets health like any other player, and killing the VIP is an ordinary kill | Bots, `as_oilrig` |
| Map without a goal | Yes | As usual | Bots, `boot_camp` |
| Terrorist, Counter-Terrorist | Yes | The same for both, a teammate gives nothing. With `mp_freeforall` everyone is an enemy | Bots |
| Spectator, player without a team | Nothing to do | They cannot kill | |
| Dead player | No | Nothing for a grenade that kills after the death of its owner, no text either | Bots |
| Full health, health above the limit | No | The health stays as it is, no text | Bots |
| Knife in the hands while a thrown grenade kills | Yes | Counts as a grenade | Bots with a real grenade |
| Several kills in a row | Yes | Health for every kill, the number in the text adds up while it is visible | Bots, and in the game |
| Start of a round, between rounds | Yes | The game gives full health at a spawn. A streak goes on | Bots |
| `sv_restart` | Yes | The rounds are counted from the first one again, the streaks end | Bots |
| Server without new rounds | Yes | Works with `khl_start_round 1`, never with a higher value | Bots, `mp_round_infinite` |
| Change of the team | Yes | The teams are compared at the moment of the kill | Bots |
| Flag lost or got during the game | Yes | Counts from the next kill | Bots |
| New player in the slot of another one | Yes | Does not inherit the streak | Bots |
| Change of the map | Yes | Everything starts again, nothing is saved | Bots, five maps in a row |
| Config of version 1.0.0 | Yes | `khl_access "t"` stays in it and limits the health to this flag | Bots, `cs_assault` |
| Full server | Yes | The last slot works too | Bots, 32 players |
| Empty server | Nothing to do | There is nobody to kill | |
| Bots, HLTV | Bots | A bot gets health by the same rules, but no text. HLTV never kills | Bots |
| Texts of other plugins | Yes | Takes one of the four channels and replaces only itself | Bots, and in the game |
| KillFade on the same server | Yes | The text stands over the color | In the game |

## Settings together

Settings that take part in one decision are checked in every combination by `killheal_settings.sma`, with the values that matter: off, on, default, both limits and a wrong one.

| Decision | Settings and states | What wins |
| --- | --- | --- |
| Who gets health and how much | `khl_access` and the flags of the player, `khl_start_round` and the round, the kind of kill and its amount, `khl_max_health`, `khl_streak`, `khl_streak_max`, the health of the player and their kills in this life | Empty `khl_access`: everyone. No access or too early a round: nothing. `0` for this kind of kill: nothing, also with a streak. Then the amount with the streak, of which `khl_streak_max` limits only what the streak adds. `khl_max_health` limits what is added and takes nothing away |
| Look of the text | `khl_hud`, `khl_hud_color`, `khl_hud_position`, `khl_hud_time` | `khl_hud 0`: no text, the health is given. A wrong color or place is replaced with the default one, the other settings stay |
