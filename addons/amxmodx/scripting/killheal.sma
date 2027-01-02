// KillHeal: players get health for killing enemies
// https://slot32-amxx.github.io/killheal/
//
// Copyright (c) 2026 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/killheal/blob/main/LICENSE

#include <amxmodx>
#include <reapi>
#include <slot32>
#include <killheal>

#pragma semicolon 1

#if S32_VERSION < 10500
	#error This plugin needs slot32.inc 1.5.0 or newer
#endif

new const PLUGIN_NAME[] = "KillHeal";
new const PLUGIN_VERSION[] = "1.1.0";
new const PLUGIN_AUTHOR[] = "belomaxorka";

new const DEFAULT_COLOR[] = "0 255 0";
new const DEFAULT_POSITION[] = "-1.0 0.15";

const Float:HUD_FADE_IN = 0.1;
const Float:HUD_FADE_OUT = 0.2;

enum PlayerInfo
{
	Player_Streak, // enemies killed in this life
	Player_Shown, // number in the text on the screen
	Float:Player_ShownUntil
};

new g_ePlayers[MAX_PLAYERS + 1][PlayerInfo];

new g_iHudSync;
new g_iForwardPre;
new g_iForwardPost;

new g_szAccess[32];
new g_iStartRound;
new g_iHealth[KhlKill];
new g_iMaxHealth;
new g_iStreakHealth;
new g_iStreakMax;
new bool:g_bHud;
new g_szHudColor[32];
new g_szHudPosition[32];
new Float:g_flHudTime;

public plugin_natives()
{
	register_library(KHL_LIBRARY);
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);
	s32_register_dictionary("killheal.txt");

	// Nothing is printed to the chat, so there is no cvar for a tag
	s32_init();
	bind_pcvar_string(create_cvar("khl_access", "", _, "Flags from users.ini that allow to get health, any of them is enough. Empty or 0 for everyone"), g_szAccess, charsmax(g_szAccess));
	bind_pcvar_num(create_cvar("khl_start_round", "1", _, "Round from which players get health, 1 for always. The count starts again after sv_restart", true, 1.0), g_iStartRound);
	bind_pcvar_num(create_cvar("khl_health", "5", _, "Health for killing an enemy, 0 for none", true, 0.0, true, 255.0), g_iHealth[KHL_KILL_NORMAL]);
	bind_pcvar_num(create_cvar("khl_health_head", "10", _, "Health for killing an enemy with a shot in the head, 0 for none", true, 0.0, true, 255.0), g_iHealth[KHL_KILL_HEAD]);
	bind_pcvar_num(create_cvar("khl_health_knife", "30", _, "Health for killing an enemy with a knife, also in the head, 0 for none", true, 0.0, true, 255.0), g_iHealth[KHL_KILL_KNIFE]);
	bind_pcvar_num(create_cvar("khl_health_grenade", "15", _, "Health for killing an enemy with a grenade, 0 for none", true, 0.0, true, 255.0), g_iHealth[KHL_KILL_GRENADE]);
	bind_pcvar_num(create_cvar("khl_max_health", "100", _, "Health is not raised above this limit. A player who already has more keeps it", true, 1.0, true, 255.0), g_iMaxHealth);
	bind_pcvar_num(create_cvar("khl_streak", "0", _, "How much more health every further kill in one life gives: with 2 and khl_health 5 it is 5, 7, 9 and so on. 0 to turn it off", true, 0.0, true, 100.0), g_iStreakHealth);
	bind_pcvar_num(create_cvar("khl_streak_max", "0", _, "The most health khl_streak can add to one kill: with 4 and the example above it is 5, 7, 9, 9 and so on. 0 for no limit", true, 0.0, true, 255.0), g_iStreakMax);
	bind_pcvar_num(create_cvar("khl_hud", "1", _, "Show the player how much health they got, 0 for no text", true, 0.0, true, 1.0), g_bHud);
	bind_pcvar_string(create_cvar("khl_hud_color", DEFAULT_COLOR, _, "Color of the text: red green blue, each from 0 to 255"), g_szHudColor, charsmax(g_szHudColor));
	bind_pcvar_string(create_cvar("khl_hud_position", DEFAULT_POSITION, _, "Place of the text: from the left and from the top, each from 0.0 to 1.0, or -1.0 for the center"), g_szHudPosition, charsmax(g_szHudPosition));
	bind_pcvar_float(create_cvar("khl_hud_time", "1.0", _, "Seconds for which the text stays", true, 0.1, true, 10.0), g_flHudTime);
	AutoExecConfig(true, "killheal");

	RegisterHookChain(RG_CSGameRules_PlayerKilled, "OnPlayerKilled", true);
	RegisterHookChain(RG_CBasePlayer_Killed, "OnPlayerDied", true);
	RegisterHookChain(RG_CSGameRules_RestartRound, "OnRestartRound", false);

	g_iHudSync = CreateHudSyncObj();
	g_iForwardPre = CreateMultiForward("khl_heal_pre", ET_STOP, FP_CELL, FP_CELL, FP_CELL, FP_CELL, FP_CELL);
	g_iForwardPost = CreateMultiForward("khl_heal_post", ET_IGNORE, FP_CELL, FP_CELL, FP_CELL, FP_CELL, FP_CELL);
}

public OnConfigsExecuted()
{
	new iColor[3], Float:flPosition[2];

	if (!ParseColor(g_szHudColor, iColor))
	{
		log_amx("khl_hud_color: ^"%s^" is not a color like ^"%s^", the default one is used", g_szHudColor, DEFAULT_COLOR);
	}

	if (!ParsePosition(g_szHudPosition, flPosition))
	{
		log_amx("khl_hud_position: ^"%s^" is not a place like ^"%s^", the default one is used", g_szHudPosition, DEFAULT_POSITION);
	}
}

public client_putinserver(id)
{
	ResetPlayer(id);
}

public client_disconnected(id)
{
	ResetPlayer(id);
}

// Not in OnPlayerKilled(): the game does not call it for the victims of the planted bomb
public OnPlayerDied(const id)
{
	ResetPlayer(id);
}

public OnRestartRound()
{
	// Also set when the game commences. An ordinary new round does not end a streak
	if (!get_member_game(m_bCompleteReset))
	{
		return;
	}

	for (new id = 1; id <= MaxClients; id++)
	{
		ResetPlayer(id);
	}
}

public OnPlayerKilled(const iVictim, const iKiller, const iInflictor)
{
	// The game itself decides who is an enemy here, mp_freeforall included. A suicide is a "teammate" too
	if (!is_user_alive(iKiller) || rg_player_relationship(iVictim, iKiller) == GR_TEAMMATE)
	{
		return;
	}

	// Every kill counts, or a player who gets the flag in the middle of a streak would start from the first one
	new iStreak = ++g_ePlayers[iKiller][Player_Streak];

	if (get_member_game(m_iTotalRoundsPlayed) + 1 < g_iStartRound || !s32_has_access(iKiller, g_szAccess))
	{
		return;
	}

	new KhlKill:iKill = GetKill(iVictim, iKiller, iInflictor);

	if (!g_iHealth[iKill])
	{
		return;
	}

	new iMore = (iStreak - 1) * g_iStreakHealth;

	if (g_iStreakMax)
	{
		iMore = min(iMore, g_iStreakMax);
	}

	new Float:flHealth = Float:get_entvar(iKiller, var_health);
	new Float:flNewHealth = floatmin(flHealth + float(g_iHealth[iKill] + iMore), float(g_iMaxHealth));

	if (flNewHealth <= flHealth)
	{
		return;
	}

	// The game shows whole numbers, falling damage may leave a fraction
	new iAdded = floatround(flNewHealth, floatround_floor) - floatround(flHealth, floatround_floor);
	new iResult;
	ExecuteForward(g_iForwardPre, iResult, iKiller, iVictim, iKill, iAdded, iStreak);

	if (iResult >= PLUGIN_HANDLED)
	{
		return;
	}

	set_entvar(iKiller, var_health, flNewHealth);

	if (g_bHud)
	{
		ShowAdded(iKiller, iAdded);
	}

	ExecuteForward(g_iForwardPost, iResult, iKiller, iVictim, iKill, iAdded, iStreak);
}

KhlKill:GetKill(const iVictim, const iKiller, const iInflictor)
{
	// Not the weapon in the hands: the killer may have changed it since the throw
	if (get_member(iVictim, m_bKilledByGrenade))
	{
		return KHL_KILL_GRENADE;
	}

	// This is how the game finds the weapon for the death notice
	if (iInflictor == iKiller)
	{
		new iItem = get_member(iKiller, m_pActiveItem);

		if (!is_nullent(iItem) && WeaponIdType:get_member(iItem, m_iId) == WEAPON_KNIFE)
		{
			return KHL_KILL_KNIFE;
		}
	}

	return get_member(iVictim, m_bHeadshotKilled) ? KHL_KILL_HEAD : KHL_KILL_NORMAL;
}

ResetPlayer(const id)
{
	g_ePlayers[id][Player_Streak] = 0;
	g_ePlayers[id][Player_Shown] = 0;
	g_ePlayers[id][Player_ShownUntil] = 0.0;
}

ShowAdded(const id, const iAdded)
{
	new Float:flNow = get_gametime();

	// The new text replaces the old one. Two enemies killed with one grenade would show only the second half
	if (flNow >= g_ePlayers[id][Player_ShownUntil])
	{
		g_ePlayers[id][Player_Shown] = 0;
	}

	g_ePlayers[id][Player_Shown] += iAdded;
	g_ePlayers[id][Player_ShownUntil] = flNow + HUD_FADE_IN + g_flHudTime;

	// The engine drops messages to fake clients
	if (get_entvar(id, var_flags) & FL_FAKECLIENT)
	{
		return;
	}

	new iColor[3], Float:flPosition[2];

	if (!ParseColor(g_szHudColor, iColor))
	{
		ParseColor(DEFAULT_COLOR, iColor);
	}

	if (!ParsePosition(g_szHudPosition, flPosition))
	{
		ParsePosition(DEFAULT_POSITION, flPosition);
	}

	set_hudmessage(iColor[0], iColor[1], iColor[2], flPosition[0], flPosition[1], 0, 0.0, g_flHudTime, HUD_FADE_IN, HUD_FADE_OUT);
	ShowSyncHudMsg(id, g_iHudSync, "%l", "KHL_HEALTH_ADDED", g_ePlayers[id][Player_Shown]);
}

bool:ParseColor(const szText[], iColor[3])
{
	new szPart[3][8], szRest[32];

	if (parse(szText, szPart[0], charsmax(szPart[]), szPart[1], charsmax(szPart[]), szPart[2], charsmax(szPart[]), szRest, charsmax(szRest)) != 3)
	{
		return false;
	}

	for (new i = 0; i < 3; i++)
	{
		iColor[i] = str_to_num(szPart[i]);

		if (!is_str_num(szPart[i]) || iColor[i] > 255)
		{
			return false;
		}
	}

	return true;
}

bool:ParsePosition(const szText[], Float:flPosition[2])
{
	new szPart[2][16], szRest[32];

	if (parse(szText, szPart[0], charsmax(szPart[]), szPart[1], charsmax(szPart[]), szRest, charsmax(szRest)) != 2)
	{
		return false;
	}

	for (new i = 0; i < 2; i++)
	{
		new iEnd;
		flPosition[i] = strtof(szPart[i], iEnd);

		if (!iEnd || szPart[i][iEnd] || (flPosition[i] != -1.0 && !(0.0 <= flPosition[i] <= 1.0)))
		{
			return false;
		}
	}

	return true;
}
