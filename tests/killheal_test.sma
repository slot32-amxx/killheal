// Checks who gets health, how much and what stands on the screen. Goes on in killheal_maps.sma
#include "killheal_util.inc"

#pragma semicolon 1

new const CONFIG[] = "addons/amxmodx/configs/plugins/killheal.cfg";

new g_iKiller, g_iMate, g_iEnemy, g_iFlagged, g_iBot;
new bool:g_bActive;

public plugin_init()
{
	register_plugin("KillHeal Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (!equal(szMap, "de_dust2"))
	{
		return;
	}

	delete_file(RESULTS);
	StartUtil();
	g_bActive = true;
}

public OnConfigsExecuted()
{
	if (g_bActive)
	{
		set_task(0.5, "TestDefaults");
	}
}

public TestDefaults()
{
	new szAccess[32];
	get_cvar_string("khl_access", szAccess, charsmax(szAccess));
	Check(bool:file_exists(CONFIG), "the config is created");
	Check(!szAccess[0], "everyone has access by default (%s)", szAccess);
	Check(bool:LibraryExists(KHL_LIBRARY, LibType_Library), "other plugins can find the library");

	g_iKiller = CreatePlayer("Killer", TEAM_CT);
	g_iMate = CreatePlayer("Mate", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);
	g_iFlagged = CreatePlayer("Flagged", TEAM_CT, "t");
	g_iBot = CreateBot("Bot", TEAM_CT);

	Check(Kill(g_iKiller, g_iEnemy) == 5 && IsText(g_iKiller, "+5HP"), "a kill gives 5 health to a player without flags and shows it");
	Check(IsNear(g_eTexts[g_iKiller][Text_X], -1.0) && IsNear(g_eTexts[g_iKiller][Text_Y], 0.15) && IsNear(g_eTexts[g_iKiller][Text_Hold], 1.0), "in the center, above the crosshair, for a second");
	Check(IsColor(g_iKiller, 0, 255, 0), "the text is green");
	Check(!g_eTexts[g_iEnemy][Text_Count] && !g_eTexts[g_iMate][Text_Count], "nobody else sees it");
	Check(g_iPre == 1 && g_iPost == 1 && IsHealed(g_ePre, KHL_KILL_NORMAL, 5, 1) && IsHealed(g_ePost, KHL_KILL_NORMAL, 5, 1), "both forwards are called with the same values");

	set_task(1.5, "TestKinds");
}

public TestKinds()
{
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_HEAD) == 10 && g_ePost[Healed_Kill] == KHL_KILL_HEAD, "a shot in the head gives 10");
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_KNIFE) == 30 && g_ePost[Healed_Kill] == KHL_KILL_KNIFE, "a knife gives 30");
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_GRENADE) == 15 && g_ePost[Healed_Kill] == KHL_KILL_GRENADE, "a grenade gives 15");

	rg_round_respawn(g_iEnemy);
	SetHealth(g_iKiller, 50.0);
	TakeKnife(g_iKiller);
	set_member(g_iEnemy, m_LastHitGroup, HITGROUP_HEAD);
	Damage(g_iKiller, g_iKiller, g_iEnemy, DMG_BULLET);
	Check(GetHealth(g_iKiller) == 80 && g_ePost[Healed_Kill] == KHL_KILL_KNIFE, "a knife in the head counts as a knife");

	TakeKnife(g_iKiller);
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_GRENADE) == 15, "a grenade counts as a grenade while the killer holds the knife");

	Check(Kill(g_iKiller, g_iEnemy, _, 95.0) == 5 && Kill(g_iKiller, g_iEnemy, KHL_KILL_HEAD, 95.0) == 5 && g_ePost[Healed_Health] == 5, "only what fits under the limit is added");
	Check(Kill(g_iKiller, g_iEnemy, _, 100.0) == 0 && !g_iPre && !g_eTexts[g_iKiller][Text_Count], "nothing happens with full health");
	Check(Kill(g_iKiller, g_iEnemy, _, 150.0) == 0 && !g_iPre && !g_eTexts[g_iKiller][Text_Count], "health above the limit stays as it is");
	Check(Kill(g_iKiller, g_iEnemy, _, 96.5) == 4 && g_ePost[Healed_Health] == 4 && IsNear(Float:get_entvar(g_iKiller, var_health), 100.0), "a fraction does not get over the limit, the number is what the player sees");

	set_task(1.5, "TestAccess");
}

public TestAccess()
{
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_HEAD, 95.0) == 5 && IsText(g_iKiller, "+5HP"), "the text shows what has been added, not the setting");

	MakeFake(g_iBot);
	Check(Kill(g_iBot, g_iEnemy) == 5 && g_iPost == 1 && !g_eTexts[g_iBot][Text_Count], "a bot without flags gets health, nothing is sent to it");

	set_cvar_string("khl_access", "t");
	Check(Kill(g_iKiller, g_iEnemy) == 0 && !g_iPre && !g_eTexts[g_iKiller][Text_Count], "khl_access t: nothing without the flag");
	Check(Kill(g_iFlagged, g_iEnemy) == 5, "khl_access t: a player with the flag gets health");
	remove_user_flags(g_iFlagged);
	Check(Kill(g_iFlagged, g_iEnemy) == 0, "a player who has lost the flag gets nothing");
	set_user_flags(g_iFlagged, read_flags("t"));
	Check(Kill(g_iFlagged, g_iEnemy) == 5, "a player who has got it back gets health at once");
	MakeFake(g_iBot);
	Check(Kill(g_iBot, g_iEnemy) == 0, "khl_access t: a bot without the flag gets nothing");
	set_user_flags(g_iBot, read_flags("t"));
	Check(Kill(g_iBot, g_iEnemy) == 5, "khl_access t: a bot with the flag gets health");
	set_cvar_string("khl_access", "0");
	Check(Kill(g_iKiller, g_iEnemy) == 5, "khl_access 0 is for everyone");
	set_cvar_string("khl_access", "");
	Check(Kill(g_iKiller, g_iEnemy) == 5, "an empty khl_access is for everyone");

	Check(Kill(g_iKiller, g_iMate) == 0 && !g_iPre, "nothing for a teammate");
	set_cvar_num("mp_freeforall", 1);
	Check(Kill(g_iKiller, g_iMate) == 5, "everyone is an enemy with mp_freeforall");
	Kill(g_iKiller, g_iKiller);
	Check(!g_iPre && !is_user_alive(g_iKiller), "a suicide gives nothing with mp_freeforall");
	set_cvar_num("mp_freeforall", 0);
	rg_round_respawn(g_iKiller);
	Kill(g_iKiller, g_iKiller);
	Check(!g_iPre && !g_eTexts[g_iKiller][Text_Count] && !is_user_alive(g_iKiller), "a suicide gives nothing");

	Kill(g_iKiller, g_iEnemy, KHL_KILL_GRENADE);
	Check(!g_iPre && !g_eTexts[g_iKiller][Text_Count] && !is_user_alive(g_iKiller) && GetHealth(g_iKiller) <= 0, "nothing for a grenade that kills after the death of its owner");
	rg_round_respawn(g_iKiller);

	g_bCancel = true;
	Check(Kill(g_iKiller, g_iEnemy) == 0 && g_iPre == 1 && !g_iPost && !g_eTexts[g_iKiller][Text_Count], "another plugin can cancel it");
	g_bCancel = false;

	set_task(1.5, "TestSum");
}

public TestSum()
{
	Kill(g_iKiller, g_iEnemy);
	new iChannel = g_eTexts[g_iKiller][Text_Channel];
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_HEAD) == 10 && IsText(g_iKiller, "+15HP"), "the text adds up while it is visible, the health does not");
	Check(g_eTexts[g_iKiller][Text_Channel] == iChannel, "the new text takes the place of the old one and not one more channel");
	set_task(0.8, "TestSumGoesOn");
}

public TestSumGoesOn()
{
	Kill(g_iKiller, g_iEnemy);
	Check(IsText(g_iKiller, "+20HP"), "every kill keeps the sum for another second");
	set_task(1.3, "TestSumEnds");
}

public TestSumEnds()
{
	Kill(g_iKiller, g_iEnemy);
	Check(IsText(g_iKiller, "+5HP"), "after the text has gone the count starts again");

	// Four texts of other plugins take all channels
	for (new i = 1; i <= 4; i++)
	{
		set_hudmessage(255, 255, 255, 0.1, 0.1 * i, 0, 0.0, 5.0, 0.0, 0.0, -1);
		show_hudmessage(g_iKiller, "Other %d", i);
	}

	Kill(g_iKiller, g_iEnemy);
	Check(g_eTexts[g_iKiller][Text_Count] == 1 && 1 <= g_eTexts[g_iKiller][Text_Channel] <= 4, "the text works next to those of other plugins");

	set_cvar_num("khl_hud", 0);
	Check(Kill(g_iKiller, g_iEnemy) == 5 && g_iPost == 1 && !g_eTexts[g_iKiller][Text_Count], "khl_hud 0: health without the text");
	set_cvar_num("khl_hud", 1);

	TestStreak();
	TestGrenade();
}

TestStreak()
{
	Kill(g_iKiller, g_iKiller);
	rg_round_respawn(g_iKiller);
	Kill(g_iKiller, g_iEnemy);
	Check(Kill(g_iKiller, g_iEnemy) == 5 && g_ePost[Healed_Streak] == 2, "a streak gives nothing more by default, but is counted");

	set_cvar_num("khl_streak", 2);
	Check(Kill(g_iKiller, g_iEnemy) == 9 && Kill(g_iKiller, g_iEnemy) == 11, "khl_streak 2: the third kill gives 9, the fourth one 11");
	Kill(g_iKiller, g_iMate);
	Check(Kill(g_iKiller, g_iEnemy) == 13, "a teammate does not count");
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_HEAD) == 20 && Kill(g_iKiller, g_iEnemy, _, 90.0) == 10, "it is added to every kind of kill and stays under the limit");

	set_cvar_string("khl_access", "t");
	Kill(g_iKiller, g_iEnemy);
	set_cvar_string("khl_access", "");
	Check(Kill(g_iKiller, g_iEnemy) == 21, "kills without the flag count too");

	Kill(g_iEnemy, g_iKiller);
	rg_round_respawn(g_iKiller);
	Check(Kill(g_iKiller, g_iEnemy) == 5, "a death ends the streak");
	Check(Kill(g_iKiller, g_iEnemy) == 7, "and a new one starts");

	// The game does not count this as a kill, the planter is the attacker
	new iBomb = rg_create_entity("grenade");
	g_iPre = 0;
	Damage(iBomb, g_iEnemy, g_iKiller, DMG_BLAST);
	Check(!is_user_alive(g_iKiller) && !g_iPre, "a victim of the bomb gives nothing");
	rg_remove_entity(iBomb);
	rg_round_respawn(g_iKiller);
	Check(Kill(g_iKiller, g_iEnemy) == 5, "a death from the bomb ends the streak");

	set_cvar_num("khl_streak_max", 3);
	Check(Kill(g_iKiller, g_iEnemy) == 7 && Kill(g_iKiller, g_iEnemy) == 8 && Kill(g_iKiller, g_iEnemy) == 8, "khl_streak_max 3: the streak adds 2, then 3 and no more");
	Check(Kill(g_iKiller, g_iEnemy, KHL_KILL_HEAD) == 13, "it limits what the streak adds, not the whole amount");
	set_cvar_num("khl_streak_max", 0);
	Check(Kill(g_iKiller, g_iEnemy) == 15 && g_ePost[Healed_Streak] == 6, "khl_streak_max 0: no limit, the kills above it were counted");
	set_cvar_num("khl_streak", 0);
}

// Not the damage of the test, but a real grenade
TestGrenade()
{
	rg_round_respawn(g_iEnemy);
	SetHealth(g_iKiller, 40.0);
	SetHealth(g_iEnemy, 1.0);
	TakeKnife(g_iKiller);
	g_iPre = g_iPost = 0;

	new Float:vecOrigin[3];
	get_entvar(g_iEnemy, var_origin, vecOrigin);
	rg_spawn_grenade(WEAPON_HEGRENADE, g_iKiller, vecOrigin, Float:{ 0.0, 0.0, 0.0 }, 0.3, TEAM_CT);
	set_task(1.0, "TestExplosion");
}

public TestExplosion()
{
	Check(!is_user_alive(g_iEnemy) && g_iPost == 1 && IsHealed(g_ePost, KHL_KILL_GRENADE, 15, g_ePost[Healed_Streak]), "a real grenade gives 15 although the killer holds the knife");
	server_cmd("changelevel cs_office");
}

bool:IsHealed(const eHealed[Healed], const KhlKill:iKill, const iHealth, const iStreak)
{
	return eHealed[Healed_Player] == g_iKiller && eHealed[Healed_Victim] == g_iEnemy && eHealed[Healed_Kill] == iKill && eHealed[Healed_Health] == iHealth && eHealed[Healed_Streak] == iStreak;
}

bool:IsColor(const id, const iRed, const iGreen, const iBlue)
{
	return g_eTexts[id][Text_Color][0] == iRed && g_eTexts[id][Text_Color][1] == iGreen && g_eTexts[id][Text_Color][2] == iBlue;
}
