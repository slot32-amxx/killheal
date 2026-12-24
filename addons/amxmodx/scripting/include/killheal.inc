// API of KillHeal
// https://slot32-amxx.github.io/killheal/
//
// Copyright (c) 2026 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/killheal/blob/main/LICENSE

#if defined _killheal_included
	#endinput
#endif
#define _killheal_included

/** Library name for LibraryExists(). */
#define KHL_LIBRARY "killheal"

/** How the enemy has been killed. A knife counts as a knife wherever it hits. */
enum KhlKill
{
	KHL_KILL_NORMAL,
	KHL_KILL_HEAD,
	KHL_KILL_KNIFE,
	KHL_KILL_GRENADE
};

/**
 * Called before a player gets health for killing an enemy.
 * Not called if the player would get nothing: no access, too early a round, health at the limit or above it,
 * 0 in the setting for this kind of kill, or the player is dead.
 *
 * @param id            Player who has killed an enemy
 * @param iVictim       Player who has been killed
 * @param iKill         How the enemy has been killed, one of the KHL_KILL_ constants
 * @param iHealth       Health the player will get. Less than in the settings if the rest would be above the limit
 * @param iStreak       Enemies the player has killed in this life, with this one
 *
 * @return              PLUGIN_CONTINUE to allow, PLUGIN_HANDLED to leave the health as it is
 * @since 1.0.0
 */
forward khl_heal_pre(const id, const iVictim, const KhlKill:iKill, const iHealth, const iStreak);

/**
 * Called after a player has got health for killing an enemy. Not called if another plugin has cancelled it.
 *
 * @param id            Player who has killed an enemy
 * @param iVictim       Player who has been killed
 * @param iKill         How the enemy has been killed, one of the KHL_KILL_ constants
 * @param iHealth       Health the player has got
 * @param iStreak       Enemies the player has killed in this life, with this one
 * @since 1.0.0
 */
forward khl_heal_post(const id, const iVictim, const KhlKill:iKill, const iHealth, const iStreak);
