/**
*   Copyright (c) 2026 Mikk155 and contributors of bts_rc
*
*   Permission is hereby granted, free of charge, to any person obtaining a copy
*   of this software to use, copy, modify, merge, publish, distribute, sublicense,
*   and/or sell copies of the Software under the following conditions:
*
*   A reference to the original project must be included in all copies or substantial
*   portions of the Software. This must include, at minimum, a URL to:
*   https://github.com/Sven-Community/map-bts-rc
*
*   The above copyright notice and this permission notice shall be included in all
*   copies of the Software when distributed as a whole.
*
*   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
**/

#include "../../../mikk155/Entity/Create"
#include "../../../mikk155/Entity/Entity"
#include "../../../mikk155/Entity/Precache"
#include "../../../mikk155/fmt/ColorMap"
#include "../../../mikk155/Logger/v2"
#include "../../../mikk155/meta_api"
#include "../../../mikk155/meta_api/json/v1"
#include "../../../mikk155/meta_api/json/v2"
#include "../../../mikk155/meta_api/json/v2/schema"
#include "../../../mikk155/meta_api/json/v2/fmt/ToStringDictionary"
#include "../../../mikk155/Player/ChatColor"
#include "../../../mikk155/Player/ClientPrediction"
#include "../../../mikk155/Player/GetUniqueID"
#include "../../../mikk155/Player/GiveItem"
#include "../../../mikk155/Player/IsFacing"
#include "../../../mikk155/Player/MultiTouch"
#include "../../../mikk155/Player/ScreenFade"
#include "../../../mikk155/SemanticVersion"
#include "../../../mikk155/Server/chrono/v1"
#include "../../../mikk155/Server/FreeEdicts"
#include "../../../mikk155/String/bool"
#include "../../../mikk155/String/Vector"
#include "../../../mikk155/TextMenu/v1"

#include "MapConfig"
#include "CustomKeyValues"
#include "Difficulty"
#include "CommandContext"
#include "EntityOverriden"
#include "Logger"
#include "models"
#include "PlayerClass"
#include "Precache"
#include "test_chamber"

TextMenu::v1::Menu g_ClassSelectionMenu;

// Boolean supposed to be true on Github while development. this is set to false when a release is generated.
const bool g_Debug = true;

const SemanticVersion g_ScriptsVersion( 4, 11, 1 );

enum MAP
{
    // bts_rc_test_chamber (or anything else.)
    TEST_CHAMBER = 0,
    // bts_rc_intro
    INTRO,
    // bts_rc
    SIMULATION
};

const MAP gpMap = ( string( g_Engine.mapname ) == "bts_rc" ? MAP::SIMULATION : ( string( g_Engine.mapname ) == "bts_rc_intro" ? MAP::INTRO : MAP::TEST_CHAMBER ) );

// Has the game started in the map?
bool gpGameStarted;

// Current game version
const uint32 gpGameVersion = g_Game.GetGameVersion();

// Alias to DMG_MEDKITHEAL used to identify TakeDamage has been called by a weapon of ours
const uint32 DMG_BTS_WEAPON = DMG_MEDKITHEAL; // -TODO Maybe a new unused bit? Would have to inspect the SDK to actually see DMG_MEDKITHEAL does nothing

// Get a random number between 0 and max. if RandomUint was called before the result will be stored in target user data as "RandomUint" to avoid repeating the same number in a row
uint8 RandomUint( uint8 max, CBaseEntity@ target )
{
    if( target is null )
        return 0;

    if( max == 0 )
    {
        if( g_Logger.get() !is null && g_Logger.get().critical.active )
            g_Logger.get().critical( "RandomUint called with an argument of zero!" );
        return 0;
    }

    dictionary@ data = target.GetUserData();

    uint8 lastRand;
    data.get( "RandomUint", lastRand );
    uint8 rand;

    do{ rand = Math.RandomLong( 0, max ); }
    while( rand == lastRand );

    data[ "RandomUint" ]  = rand;

    return rand;
}

/// Register a custom entity with the given classname. if internalName is empty we asume the class is named the same as the entity classname
bool CustomEntity( const string&in className, bool precacheEntity = false, const string&in internalName = String::EMPTY_STRING )
{
    if( className.IsEmpty() || g_CustomEntityFuncs.IsCustomEntity( className ) )
        return false;

    g_CustomEntityFuncs.RegisterCustomEntity( internalName.IsEmpty() ? className : internalName, className );

    if( precacheEntity )
    {
        g_Game.PrecacheOther( className );
    }

    return g_CustomEntityFuncs.IsCustomEntity( className );
}

// Set a display name to a entity this is shown as simple text (No HUD Message) on the center of the screen
void SetDebugName( CBaseEntity@ target, string&in name )
{
    if( target is null )
        return;

    auto ckv = target.GetCustomKeyvalues();
    auto nameValue = ckv.GetKeyvalue( "$s_message" );

    if( nameValue.Exists() )
        name = nameValue.GetString() + '\n' + name;

    g_EntityFuncs.DispatchKeyValue( target.edict(), "$s_message", name );
}

bool __gmodule_error__ = false;

// Stop module since the game doesn't care if MapInit had a exception and will call apActivate/MapStart regardless.
bool gCheckModuleError( bool setTo )
{
    if( setTo ) {
        bool hadError = __gmodule_error__;
        __gmodule_error__ = setTo;
        return hadError;
    }
    __gmodule_error__ = setTo;
    return false;
}

void EquipAllWeapons( CBasePlayer@ player )
{
    if( player is null )
        return;

    const array<string>@ weaponNames = g_WeaponsConfig.WeaponNames();
    uint length = weaponNames.length();

    for( uint ui = 0; ui < length; ui++ )
    {
        const string weapon_name = weaponNames[ui];

        Player::GiveItem( player, weapon_name );

        CBasePlayerItem@ item = player.HasNamedPlayerItem( weapon_name );

        if( item is null )
            continue;

        CBasePlayerWeapon@ weapon = cast<CBasePlayerWeapon@>( item );

        if( weapon is null )
            continue;

        if( weapon.m_iPrimaryAmmoType > 0 )
        {
            player.m_rgAmmo( weapon.m_iPrimaryAmmoType, weapon.iMaxAmmo1() );
        }

        weapon.m_iClip = weapon.iMaxClip();

        if( weapon.m_iSecondaryAmmoType > 0 )
        {
            player.m_rgAmmo( weapon.m_iSecondaryAmmoType, weapon.iMaxAmmo2() );
        }
    }

    player.pev.armorvalue = player.pev.armortype;
    player.pev.health = player.pev.max_health;
}

void EquipAllWeapons( CBaseEntity@ activator, CBaseEntity@ caller, USE_TYPE use_type, float value )
{
    if( activator !is null && activator.IsPlayer() )
        EquipAllWeapons( cast<CBasePlayer@>( activator ) );
}

namespace util
{
    // Fix stupid double trace at CBasePlayerWeapon::FireBullets
    // Because some dumb ass though it would be cool to make a new trace line alo CS to pass through victim
    // BUT they trace line BEFORE calling the fucking Take/Trace-Damage hooks!
    namespace Trace
    {
        EHandle __EntIgnore__;
        Vector __StartPoint__;
        float __ShouldFix__;

        void Prepare( CBaseEntity@ owner, const Vector&in vecSrc )
        {
            __ShouldFix__ = g_Engine.time;
            __StartPoint__ = vecSrc;
            __EntIgnore__ = EHandle( owner );
        }

        void Fix()
        {
            if( __ShouldFix__ != g_Engine.time )
                return;

            __ShouldFix__ = 0;

            CBasePlayer@ player = null;
            CBaseEntity@ entity = null;
            edict_t@ edict = null;

            if( !__EntIgnore__.IsValid()
            || ( @entity = __EntIgnore__.GetEntity() ) is null
            || ( @edict = entity.edict() ) is null
            || ( !entity.IsPlayer() )
            || ( @player = cast<CBasePlayer@>( entity ) ) is null )
                return;

            // Get the global trace (The one traced AGAIN at FireBullets)
            TraceResult tr = g_Utility.GetGlobalTrace();

            // Alien grunt for example won't trace again if hit in armor so we shouldn't tracing again
            if( tr.pHit is null
            || tr.pHit.vars.classname == "worldspawn" )
            {
                TraceResult tr2;
                g_Utility.TraceLine(
                    __StartPoint__,
                    tr.vecEndPos,
                    IGNORE_MONSTERS::dont_ignore_monsters,
                    IGNORE_GLASS::dont_ignore_glass,
                    edict,
                    tr2
                );
            }
        }
    }
}

namespace util
{
    /**
     * @brief Scales a value linearly between @p min and @p max based on the current or simulated player count.
     *
     * When there is 1 (or 0) player connected, returns @p min.
     * As the player count approaches `g_Engine.maxClients`, the value scales linearly toward @p max.
     * The final scaled value is rounded away from @p min (ceiling when scaling up, floor when scaling down).
     *
     * @param[in] min The baseline value used when only a single player is in the server.
     * @param[in] max The target value used when the server reaches `g_Engine.maxClients`.
     * @param[in] simulated Optional simulated player count (clamped to `[0, g_Engine.maxClients]`).
     *                      If `0`, uses the active player count from `g_PlayerFuncs.GetNumPlayers()`.
     *
     * @return The resulting interpolated and rounded value.
     */
    float ScalePlayers( float min, float max, int simulated = 0 )
    {
        simulated = Math.min( Math.max( simulated, 0 ), g_Engine.maxClients );

        if( simulated == 0 )
        {
            simulated = g_PlayerFuncs.GetNumPlayers();
        }

        if( g_Engine.maxClients <= 1 || simulated <= 1 )
        {
            return min;
        }

        float t = float( simulated - 1 ) / float( g_Engine.maxClients - 1 );

        t = Math.clamp( 0.0f, 1.0f, t );

        float scaled = min + t * ( max - min );

        return ( min <= max ) ? Math.Ceil( scaled ) : Math.Floor( scaled );
    }

    /**
     * @brief Scales a value linearly between @p min and @p max based on the current or simulated difficulty.
     *
     * When the difficulty is `Difficulty::Storymode` (0), returns @p min.
     * As the difficulty approaches `Difficulty::TorturedLegacy`, the value scales linearly toward @p max.
     * The final scaled value is rounded away from @p min (ceiling when scaling up, floor when scaling down).
     *
     * @param[in] min The baseline value used when the difficulty is `Difficulty::Storymode`.
     * @param[in] max The target value used when the difficulty reaches `Difficulty::TorturedLegacy`.
     * @param[in] simulated Optional simulated difficulty level. If `-1` (or less), uses `Difficulty::Level()`.
     *
     * @return The resulting interpolated and rounded value.
     */
    float ScaleDifficulty( float min, float max, int simulated = -1 )
    {
        int difficulty = ( simulated > -1 ? simulated : int( Difficulty::Level() ) );

        switch( difficulty )
        {
            case Difficulty::Storymode:
            {
                return min;
            }
            case Difficulty::TorturedLegacy:
            {
                return max;
            }
            default:
            {
                float t = float( int( difficulty ) ) / float( int( Difficulty::__Size__ ) - 1 );

                t = Math.clamp( 0.0f, 1.0f, t );

                float scaled = min + t * ( max - min );

                return ( min <= max ) ? Math.Ceil( scaled ) : Math.Floor( scaled );
            }
        }
    }
}
