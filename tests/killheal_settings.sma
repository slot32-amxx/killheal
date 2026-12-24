// Goes through the combinations of the settings and compares each with what players should get according to the README.
// Starts after killheal_maps.sma
#include "killheal_util.inc"

#pragma semicolon 1

const PER_FRAME = 1500;

new const ACCESS[][] = { "", "0", "t", "mt" };
new const FLAGS[][] = { "z", "t" }; // without flags and with one that the last two let in
new const START_ROUNDS[] = { 1, 2, 3 };
new const AMOUNTS[] = { 0, 5, 255 };
new const LIMITS[] = { 1, 100, 255 };
new const Float:HEALTH[] = { 1.0, 50.0, 98.0, 99.5, 100.0, 150.0, 255.0 };
new const STREAK_HEALTH[] = { 0, 2, 100 };
new const STREAK_LIMITS[] = { 0, 3, 255 }; // the third kill with 2 would add 4
new const STREAKS[] = { 1, 3 };
new const KIND_CVARS[KhlKill][] = { "khl_health", "khl_health_head", "khl_health_knife", "khl_health_grenade" };

new const COLORS[][] = { "0 255 0", "255 0 128", "0 0 0", "", "red", "0 255", "0 255 0 7", "0 256 0", "0 -5 0", "0 25x 0" };
new const COLOR_VALUES[][3] = { { 0, 255, 0 }, { 255, 0, 128 }, { 0, 0, 0 } }; // the others are wrong
new const POSITIONS[][] = { "-1.0 0.15", "0.0 1.0", "0.5 -1.0", "-1 0", "", "center", "0.5", "0.1 0.2 0.3", "1.1 0.5", "0.5 -0.5", "0.5 0.5x" };
new const Float:POSITION_VALUES[][2] = { { -1.0, 0.15 }, { 0.0, 1.0 }, { 0.5, -1.0 }, { -1.0, 0.0 } };
new const Float:TIMES[] = { 0.0, 0.1, 1.0, 10.0, 99.0 };

new bool:g_bActive;
new g_iPlayer, g_iEnemy;
new g_iCase, g_iWrong;

public plugin_init()
{
	register_plugin("KillHeal Settings Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "cs_assault"))
	{
		g_bActive = true;
		StartUtil();
	}
}

public OnConfigsExecuted()
{
	if (g_bActive)
	{
		set_task(0.5, "TestStart");
	}
}

public TestStart()
{
	g_iPlayer = CreatePlayer("Player", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);
	TestOldConfig();
	TakeKnife(g_iPlayer);
	TakeGun(g_iPlayer);
	TestLook();
	TestAmounts();
}

// killheal_maps.sma has left a config of version 1.0.0 for this map
TestOldConfig()
{
	new iFlagged = CreatePlayer("Flagged", TEAM_CT, "t");
	Check(Kill(g_iPlayer, g_iEnemy) == 0, "an old config with khl_access t: still nothing without the flag");
	Check(Kill(iFlagged, g_iEnemy) == 7, "an old config with khl_access t: health with the flag");
	server_cmd("kick #%d", get_user_userid(iFlagged));

	set_cvar_string("khl_access", "");
	set_cvar_num("khl_health", 5);
	rg_round_respawn(g_iEnemy);
}

// Who gets health, when and how much
public TestAmounts()
{
	new iTotal = sizeof(ACCESS) * sizeof(FLAGS) * sizeof(START_ROUNDS) * 2 * _:KhlKill * sizeof(AMOUNTS) * sizeof(LIMITS) * sizeof(HEALTH) * sizeof(STREAK_HEALTH) * sizeof(STREAK_LIMITS) * sizeof(STREAKS);

	for (new i = 0; i < PER_FRAME && g_iCase < iTotal; i++)
	{
		TestAmount(g_iCase++);
	}

	if (g_iCase < iTotal)
	{
		set_task(0.1, "TestAmounts");
		return;
	}

	Check(!g_iWrong, "%d combinations of access, flags, round, kind of kill, amount, limit, health, streak and its limit (%d wrong)", iTotal, g_iWrong);
	write_file(RESULTS, "DONE");
	server_cmd("quit");
}

TestAmount(iCase)
{
	new iAccess = Next(iCase, sizeof(ACCESS)), iFlags = Next(iCase, sizeof(FLAGS)), iStart = START_ROUNDS[Next(iCase, sizeof(START_ROUNDS))], iRound = Next(iCase, 2) + 1;
	new KhlKill:iKill = KhlKill:Next(iCase, _:KhlKill), iAmount = AMOUNTS[Next(iCase, sizeof(AMOUNTS))], iLimit = LIMITS[Next(iCase, sizeof(LIMITS))];
	new Float:flHealth = HEALTH[Next(iCase, sizeof(HEALTH))], iMore = STREAK_HEALTH[Next(iCase, sizeof(STREAK_HEALTH))], iStreak = STREAKS[Next(iCase, sizeof(STREAKS))];
	new iMoreLimit = STREAK_LIMITS[Next(iCase, sizeof(STREAK_LIMITS))];

	set_cvar_string("khl_access", ACCESS[iAccess]);
	remove_user_flags(g_iPlayer);
	set_user_flags(g_iPlayer, read_flags(FLAGS[iFlags]));
	set_cvar_num("khl_start_round", iStart);
	set_cvar_num("khl_max_health", iLimit);
	set_cvar_num("khl_streak", iMore);
	set_cvar_num("khl_streak_max", iMoreLimit);
	set_member_game(m_iTotalRoundsPlayed, iRound - 1);

	// The other kinds have an amount that no combination gives
	for (new KhlKill:i = KHL_KILL_NORMAL; i < KhlKill; i++)
	{
		set_cvar_num(KIND_CVARS[i], i == iKill ? iAmount : 77);
	}

	// What the README promises: everyone if there are no flags in the setting, otherwise any of them is enough
	new Float:flExpected = flHealth, bool:bAccess = iAccess < 2 || iFlags == 1;

	if (bAccess && iRound >= iStart && iAmount && flHealth < iLimit)
	{
		new iAdded = iMore * (iStreak - 1);

		if (iMoreLimit && iAdded > iMoreLimit)
		{
			iAdded = iMoreLimit;
		}

		flExpected = floatmin(flHealth + iAmount + iAdded, float(iLimit));
	}

	new iExpected = floatround(flExpected, floatround_floor) - floatround(flHealth, floatround_floor);

	Call("OnPlayerDied", g_iPlayer);

	for (new i = 1; i < iStreak; i++)
	{
		CallKill(iKill);
	}

	SetHealth(g_iPlayer, flHealth);
	g_iPre = g_iPost = g_eTexts[g_iPlayer][Text_Count] = 0;
	CallKill(iKill);

	new Float:flResult = Float:get_entvar(g_iPlayer, var_health), iCalls = iExpected ? 1 : 0;
	new bool:bRight = IsNear(flResult, flExpected) && g_iPre == iCalls && g_iPost == iCalls && g_eTexts[g_iPlayer][Text_Count] == iCalls;

	if (bRight && iExpected)
	{
		bRight = g_ePost[Healed_Kill] == iKill && g_ePost[Healed_Health] == iExpected && g_ePost[Healed_Streak] == iStreak;
	}

	if (!bRight && ++g_iWrong <= 5)
	{
		Check(false, "access ^"%s^", flags ^"%s^", start %d in round %d, %s %d, limit %d, health %.1f, streak %d with %d up to %d: %.1f instead of %.1f, %d texts", ACCESS[iAccess], FLAGS[iFlags], iStart, iRound, KIND_CVARS[iKill], iAmount, iLimit, flHealth,
			iStreak, iMore, iMoreLimit, flResult, flExpected, g_eTexts[g_iPlayer][Text_Count]);
	}
}

// Takes one digit of the number of the case
Next(&iCase, const iCount)
{
	new iDigit = iCase % iCount;
	iCase /= iCount;
	return iDigit;
}

// Color, place and time of the text. A wrong color does not spoil the place and the other way round
TestLook()
{
	new iWrong, iTotal;

	for (new iHud = 0; iHud < 2; iHud++)
	{
		for (new iColor = 0; iColor < sizeof(COLORS); iColor++)
		{
			for (new iPosition = 0; iPosition < sizeof(POSITIONS); iPosition++)
			{
				for (new iTime = 0; iTime < sizeof(TIMES); iTime++)
				{
					iTotal++;

					if (!TestText(iHud, iColor, iPosition, iTime) && ++iWrong <= 5)
					{
						Check(false, "text: khl_hud %d, khl_hud_color ^"%s^", khl_hud_position ^"%s^", khl_hud_time %.1f", iHud, COLORS[iColor], POSITIONS[iPosition], TIMES[iTime]);
					}
				}
			}
		}
	}

	set_cvar_num("khl_hud", 1);
	set_cvar_string("khl_hud_color", COLORS[0]);
	set_cvar_string("khl_hud_position", POSITIONS[0]);
	set_cvar_float("khl_hud_time", 1.0);
	Check(!iWrong, "%d combinations of khl_hud, color, position and time (%d wrong)", iTotal, iWrong);
}

bool:TestText(const iHud, const iColor, const iPosition, const iTime)
{
	set_cvar_num("khl_hud", iHud);
	set_cvar_string("khl_hud_color", COLORS[iColor]);
	set_cvar_string("khl_hud_position", POSITIONS[iPosition]);
	set_cvar_float("khl_hud_time", TIMES[iTime]);

	Call("OnPlayerDied", g_iPlayer);
	SetHealth(g_iPlayer, 50.0);
	g_eTexts[g_iPlayer][Text_Count] = 0;
	CallKill(KHL_KILL_NORMAL);

	if (GetHealth(g_iPlayer) != 55 || g_eTexts[g_iPlayer][Text_Count] != iHud)
	{
		return false;
	}

	if (!iHud)
	{
		return true;
	}

	new iRight = iColor < sizeof(COLOR_VALUES) ? iColor : 0, iPlace = iPosition < sizeof(POSITION_VALUES) ? iPosition : 0;

	for (new i = 0; i < 3; i++)
	{
		if (g_eTexts[g_iPlayer][Text_Color][i] != COLOR_VALUES[iRight][i])
		{
			return false;
		}
	}

	return IsNear(g_eTexts[g_iPlayer][Text_X], POSITION_VALUES[iPlace][0]) && IsNear(g_eTexts[g_iPlayer][Text_Y], POSITION_VALUES[iPlace][1])
		&& IsNear(g_eTexts[g_iPlayer][Text_Hold], floatclamp(TIMES[iTime], 0.1, 10.0)) && equal(g_eTexts[g_iPlayer][Text_Line], "+5HP");
}

// Thousands of real deaths would take too long, killheal_test.sma has them
CallKill(const KhlKill:iKill)
{
	set_member(g_iEnemy, m_bKilledByGrenade, iKill == KHL_KILL_GRENADE);
	set_member(g_iEnemy, m_bHeadshotKilled, iKill == KHL_KILL_HEAD);
	set_member(g_iPlayer, m_pActiveItem, get_member(g_iPlayer, m_rgpPlayerItems, iKill == KHL_KILL_KNIFE ? KNIFE_SLOT : PISTOL_SLOT));
	Call("OnPlayerKilled", g_iEnemy, g_iPlayer, g_iPlayer);
}
