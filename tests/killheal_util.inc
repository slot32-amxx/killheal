// What the test plugins have in common: bots that are treated like players, all kinds of kills and the texts on the screen
#include <amxmodx>
#include <fakemeta>
#include <hlsdk_const>
#include <reapi>
#include <killheal>

new const RESULTS[] = "test_results.txt";
new const PLUGIN[] = "killheal.amxx";

enum Text
{
	Text_Count,
	Text_Channel,
	Float:Text_X,
	Float:Text_Y,
	Text_Color[3],
	Float:Text_Hold,
	Text_Line[32]
};

enum Healed
{
	Healed_Player,
	Healed_Victim,
	KhlKill:Healed_Kill,
	Healed_Health,
	Healed_Streak
};

new g_eTexts[MAX_PLAYERS + 1][Text];
new g_iPre, g_iPost;
stock g_ePre[Healed], g_ePost[Healed];
new bool:g_bCancel;

StartUtil()
{
	RegisterMessage(SVC_TEMPENTITY, "OnTestText");

	set_cvar_num("mp_round_infinite", 1);
	set_cvar_num("mp_autoteambalance", 0);
	set_cvar_num("mp_limitteams", 0);
	set_cvar_num("mp_freezetime", 0);
	set_cvar_num("mp_autokick", 0);
	set_cvar_num("mp_friendlyfire", 1);
}

public OnTestText(const iMessage, const iDest, const iEntity)
{
	if (!(1 <= iEntity <= MaxClients) || GetMessageData(MsgArg, 1) != TE_TEXTMESSAGE)
	{
		return HC_CONTINUE;
	}

	g_eTexts[iEntity][Text_Count]++;
	g_eTexts[iEntity][Text_Channel] = GetMessageData(MsgArg, 2);
	g_eTexts[iEntity][Text_X] = float(GetSigned(3)) / 8192.0;
	g_eTexts[iEntity][Text_Y] = float(GetSigned(4)) / 8192.0;
	g_eTexts[iEntity][Text_Color][0] = GetMessageData(MsgArg, 6) & 0xFF;
	g_eTexts[iEntity][Text_Color][1] = GetMessageData(MsgArg, 7) & 0xFF;
	g_eTexts[iEntity][Text_Color][2] = GetMessageData(MsgArg, 8) & 0xFF;
	g_eTexts[iEntity][Text_Hold] = float(GetMessageData(MsgArg, 16) & 0xFFFF) / 256.0;
	// Effect 0 has no time of its own, the text stands right after the hold time
	GetMessageData(MsgArg, 17, g_eTexts[iEntity][Text_Line], charsmax(g_eTexts[][Text_Line]));
	return HC_CONTINUE;
}

GetSigned(const iArgument)
{
	new iValue = GetMessageData(MsgArg, iArgument) & 0xFFFF;
	return iValue > 0x7FFF ? iValue - 0x10000 : iValue;
}

public khl_heal_pre(const id, const iVictim, const KhlKill:iKill, const iHealth, const iStreak)
{
	g_iPre++;
	g_ePre[Healed_Player] = id;
	g_ePre[Healed_Victim] = iVictim;
	g_ePre[Healed_Kill] = iKill;
	g_ePre[Healed_Health] = iHealth;
	g_ePre[Healed_Streak] = iStreak;
	return g_bCancel ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}

public khl_heal_post(const id, const iVictim, const KhlKill:iKill, const iHealth, const iStreak)
{
	g_iPost++;
	g_ePost[Healed_Player] = id;
	g_ePost[Healed_Victim] = iVictim;
	g_ePost[Healed_Kill] = iKill;
	g_ePost[Healed_Health] = iHealth;
	g_ePost[Healed_Streak] = iStreak;
}

// The engine sends nothing to fake clients, without the flag it treats the bot like a player.
// "z" is what AMX Mod X gives to everyone who is not in users.ini
stock CreatePlayer(const szName[], const TeamName:iTeam, const szFlags[] = "z")
{
	new id = CreateBot(szName, iTeam);
	set_entvar(id, var_flags, get_entvar(id, var_flags) & ~FL_FAKECLIENT);
	remove_user_flags(id);
	set_user_flags(id, read_flags(szFlags));
	return id;
}

stock CreateBot(const szName[], const TeamName:iTeam)
{
	new szReject[128];
	new id = engfunc(EngFunc_CreateFakeClient, szName);
	dllfunc(DLLFunc_ClientConnect, id, szName, "127.0.0.1", szReject);
	dllfunc(DLLFunc_ClientPutInServer, id);
	rg_join_team(id, iTeam);

	if (iTeam == TEAM_TERRORIST || iTeam == TEAM_CT)
	{
		rg_round_respawn(id);
	}

	return id;
}

// The game takes this flag away at every spawn, bots of the game and of bot plugins put it back
stock MakeFake(const id)
{
	set_entvar(id, var_flags, get_entvar(id, var_flags) | FL_FAKECLIENT);
}

stock SetHealth(const id, const Float:flHealth)
{
	set_entvar(id, var_health, flHealth);
}

stock GetHealth(const id)
{
	return floatround(Float:get_entvar(id, var_health), floatround_floor);
}

// A bot that has been respawned by a plugin has no weapons
stock TakeKnife(const id)
{
	rg_give_item(id, "weapon_knife", GT_REPLACE);
	rg_switch_weapon(id, get_member(id, m_rgpPlayerItems, KNIFE_SLOT));
}

stock TakeGun(const id)
{
	rg_give_item(id, "weapon_deagle", GT_REPLACE);
	rg_switch_weapon(id, get_member(id, m_rgpPlayerItems, PISTOL_SLOT));
}

// The damage of the game itself. The killer has 50 health before it, returns how much they got
stock Kill(const iKiller, const iVictim, const KhlKill:iKill = KHL_KILL_NORMAL, const Float:flHealth = 50.0)
{
	if (!is_user_alive(iVictim))
	{
		rg_round_respawn(iVictim);
	}

	new bool:bAlive = bool:is_user_alive(iKiller);

	if (bAlive)
	{
		SetHealth(iKiller, flHealth);

		if (iKill == KHL_KILL_KNIFE)
		{
			TakeKnife(iKiller);
		}
		else if (iKill != KHL_KILL_GRENADE)
		{
			TakeGun(iKiller);
		}
	}

	new iFrom = iKill == KHL_KILL_GRENADE ? rg_create_entity("grenade") : iKiller;
	g_eTexts[iKiller][Text_Count] = g_iPre = g_iPost = 0;
	set_member(iVictim, m_LastHitGroup, iKill == KHL_KILL_HEAD ? HITGROUP_HEAD : HITGROUP_CHEST);
	Damage(iFrom, iKiller, iVictim, iKill == KHL_KILL_GRENADE ? DMG_GRENADE : DMG_BULLET);

	if (iFrom != iKiller)
	{
		rg_remove_entity(iFrom);
	}

	if (is_user_alive(iVictim))
	{
		Check(false, "the test could not kill %n", iVictim);
	}

	return bAlive ? GetHealth(iKiller) - floatround(flHealth, floatround_floor) : 0;
}

stock Damage(const iFrom, const iKiller, const iVictim, const iDamageType)
{
	rg_multidmg_clear();
	rg_multidmg_add(iFrom, iVictim, 1000.0, iDamageType);
	rg_multidmg_apply(iFrom, iKiller);
}

stock bool:IsText(const id, const szExpected[])
{
	return g_eTexts[id][Text_Count] == 1 && equal(g_eTexts[id][Text_Line], szExpected);
}

stock bool:IsNear(const Float:flValue, const Float:flExpected)
{
	return floatabs(flValue - flExpected) < 0.005;
}

stock Call(const szFunction[], const iFirst = 0, const iSecond = 0, const iThird = 0)
{
	callfunc_begin(szFunction, PLUGIN);

	if (iFirst)
	{
		callfunc_push_int(iFirst);
	}

	if (iSecond)
	{
		callfunc_push_int(iSecond);
		callfunc_push_int(iThird);
	}

	return callfunc_end();
}

stock Check(const bool:bPassed, const szName[], any:...)
{
	new szText[192];
	vformat(szText, charsmax(szText), szName, 3);
	write_file(RESULTS, fmt("%s %s", bPassed ? "PASS" : "FAIL", szText));
}
