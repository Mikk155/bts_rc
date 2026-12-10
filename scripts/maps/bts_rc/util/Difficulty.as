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

enum Difficulty
{
    Storymode = 0,
    Relaxed,
    Medium,
    Punished,
    TorturedStandard,
    TorturedLegacy,
    // Size reference
    __Size__
}

namespace Difficulty
{
    bool __HellBound__;
    Difficulty __Difficulty__;

    // Return whatever hellbound is enabled.
    const bool& HellBound()
    {
        return __HellBound__;
    }

    // Return whatever difficulty level the map is currently.
    const Difficulty& Level()
    {
        return __Difficulty__;
    }

    string ToString( const Difficulty&in diff )
    {
        switch( diff )
        {
            case Difficulty::Storymode:
                return "Story Mode (0)";
            case Difficulty::Relaxed:
                return "Relaxed (1)";
            case Difficulty::Medium:
                return "Medium (2)";
            case Difficulty::Punished:
                return "Punished (3)";
            case Difficulty::TorturedStandard:
                return "Tortured Standard (4)";
            case Difficulty::TorturedLegacy:
                return "Tortured Legacy (5)";
        }
        return String::EMPTY_STRING;
    }

    // Update difficulty
    void UpdateDifficulty( int diff, int hellbound = -1, bool silent = false )
    {
        Difficulty::__Difficulty__ = Difficulty(diff);

        if( hellbound > -1 )
        {
            Difficulty::__HellBound__ = ( hellbound == 1 );
        }

        if( g_Logger.get() !is null && g_Logger.get().info.active )
            g_Logger.get().info( "Difficulty updated to {}. hellbound={} silent={}", { Difficulty::ToString( Difficulty::Level() ), String::from_bool( Difficulty::HellBound() ), String::from_bool( silent ) } );

        if( !silent )
        {
            g_PlayerFuncs.ClientPrintAll( HUD::HUD_PRINTTALK, "The simulation difficulty has been adjusted to " + Difficulty::ToString( Difficulty::Level() ) + ( HellBound() ? " IN HELLBOUND MODE!" : "" ) + "\n" );
        }
    }

    void __MapBegin__()
    {
        if( Difficulty::HellBound() )
        {
            uint updatedPlayers = 0;
            for( int i = 0; i <= g_Engine.maxClients; i++ )
            {
                auto player = g_PlayerFuncs.FindPlayerByIndex(i);

                if( player !is null )
                {
                    UpdatePlayerData( player, util::GetClass( player ) );
                    updatedPlayers++;
                }
            }

            if( g_Logger.get() !is null && g_Logger.get().debug.active )
                g_Logger.get().debug( "Applied Hellbound player data to {} players.", { updatedPlayers } );
        }
        __Commands__();
    }
void __Commands__() {
ASCommand(
"diff",
"<number>",
"Set difficulty number",
function( CBasePlayer@ player, array<string>@ arguments )
{
    if( arguments is null || arguments.length() < 1 )
    {
        g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Provide a difficulty number 0-" + string( Difficulty::__Size__ - 1 ) + '\n' );
        return;
    }

    __Difficulty__ = Difficulty( atoi( arguments[0] ) );
    g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Set difficulty to " + ToString(__Difficulty__) + '\n' );
}, true, "vars"
);
ASCommand(
"hellbound",
"<bool>",
"Set hellbound mode",
function( CBasePlayer@ player, array<string>@ arguments )
{
    if( arguments is null || arguments.length() < 1 )
        arguments = { '0' };

    __HellBound__ = String::to_bool( arguments[0] );
    __Difficulty__ = Difficulty( atoi( arguments[0] ) );
    g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Set hellbound to " + String::from_bool( __HellBound__ ) + '\n' );
}, true, "vars"
);
}
}
