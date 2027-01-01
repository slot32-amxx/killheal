// Checks the other modes of the game, rounds and restarts. Starts after killheal_test.sma
#include "killheal_util.inc"

#pragma semicolon 1

new const CONFIG[] = "addons/amxmodx/configs/plugins/killheal.cfg";
new const MAPS[][] = { "cs_office", "as_oilrig", "boot_camp" };

new g_iMap = -1;
new g_iKiller, g_iEnemy;

public plugin_init()
{
	register_plugin("KillHeal Maps Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	for (new i = 0; i < sizeof(MAPS); i++)
	{
		if (equal(szMap, MAPS[i]))
		{
			g_iMap = i;
		}
	}

	if (g_iMap != -1)
	{
		StartUtil();
	}
}

public OnConfigsExecuted()
{
	if (g_iMap != -1)
	{
		set_task(0.5, "TestMap");
	}
}

public TestMap()
{
	g_iKiller = CreatePlayer("Killer", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);
	Check(Kill(g_iKiller, g_iEnemy) == 5 && IsText(g_iKiller, "+5HP"), "%s: a kill gives health", MAPS[g_iMap]);
	rg_round_respawn(g_iEnemy);
	Check(Kill(g_iEnemy, g_iKiller) == 5 && IsText(g_iEnemy, "+5HP"), "%s: the other team gets it too", MAPS[g_iMap]);
	rg_round_respawn(g_iKiller);
	rg_round_respawn(g_iEnemy);

	switch (g_iMap)
	{
		case 0: TestSlots();
		case 1: TestRounds();
		case 2: TestFullServer();
	}
}

TestSlots()
{
	set_cvar_num("khl_streak", 2);
	Kill(g_iKiller, g_iEnemy);
	Kill(g_iKiller, g_iEnemy);

	// The team is changed without a death here
	rg_set_user_team(g_iKiller, TEAM_TERRORIST);
	Check(Kill(g_iKiller, g_iEnemy) == 0, "the teams are compared at the moment of the kill");
	rg_set_user_team(g_iKiller, TEAM_CT);
	Check(Kill(g_iKiller, g_iEnemy) == 9, "a former teammate is an enemy again");

	server_cmd("kick #%d", get_user_userid(g_iKiller));
	set_task(0.5, "TestNewPlayer");
}

public TestNewPlayer()
{
	new id = CreatePlayer("Newcomer", TEAM_CT);
	Check(id == g_iKiller, "a new player takes the same slot");
	Check(Kill(id, g_iEnemy) == 5 && IsText(id, "+5HP"), "and inherits neither the streak nor the text");

	set_cvar_num("khl_streak", 0);
	server_cmd("changelevel as_oilrig");
}

// Rounds of the game itself, not a value set by the test
TestRounds()
{
	set_cvar_num("mp_round_infinite", 0);
	set_cvar_num("mp_round_restart_delay", 1);
	set_cvar_num("khl_start_round", 2);
	set_cvar_num("khl_streak", 2);
	// Both teams have a player: the game commences and starts the first round. Without it a kill would do that
	rg_check_win_conditions();
	set_task(5.0, "TestFirstRound");
}

public TestFirstRound()
{
	Check(get_member_game(m_iTotalRoundsPlayed) == 0, "the game has commenced");
	Check(bool:get_member(g_iKiller, m_bIsVIP), "the Counter-Terrorist is the VIP");
	Check(Kill(g_iKiller, g_iEnemy) == 0 && !g_iPre && !g_eTexts[g_iKiller][Text_Count], "nothing in the first round with khl_start_round 2");
	// The team is dead: the game ends the round
	set_task(4.0, "TestSecondRound");
}

public TestSecondRound()
{
	Check(get_member_game(m_iTotalRoundsPlayed) == 1 && is_user_alive(g_iKiller) && is_user_alive(g_iEnemy), "the second round has started");
	Check(Kill(g_iKiller, g_iEnemy) == 7, "health from the second round on, the streak goes on over a new round");
	set_cvar_num("sv_restart", 1);
	set_task(3.0, "TestRestart");
}

public TestRestart()
{
	Check(get_member_game(m_iTotalRoundsPlayed) == 0 && Kill(g_iKiller, g_iEnemy) == 0, "after sv_restart it is the first round again");
	rg_round_respawn(g_iEnemy);
	set_cvar_num("khl_start_round", 1);
	Check(Kill(g_iKiller, g_iEnemy) == 7, "sv_restart has ended the streak");
	rg_round_respawn(g_iEnemy);
	Check(bool:get_member(g_iKiller, m_bIsVIP) && Kill(g_iEnemy, g_iKiller) == 5, "killing the VIP is an ordinary kill");
	set_cvar_num("khl_streak", 0);
	server_cmd("changelevel boot_camp");
}

TestFullServer()
{
	new szName[16], iLast;

	while (get_playersnum() < MaxClients)
	{
		formatex(szName, charsmax(szName), "Player%d", get_playersnum());
		iLast = CreatePlayer(szName, TEAM_CT);
	}

	Check(iLast == MaxClients && Kill(iLast, g_iEnemy) == 5 && IsText(iLast, "+5HP"), "the last slot of a full server gets health");

	// What matters in a config of version 1.0.0
	delete_file(CONFIG);
	write_file(CONFIG, "khl_access ^"t^"");
	write_file(CONFIG, "khl_health ^"7^"");

	// Goes on in killheal_settings.sma
	server_cmd("changelevel cs_assault");
}
