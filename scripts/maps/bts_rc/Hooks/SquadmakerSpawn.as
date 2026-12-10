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

namespace Hooks
{
    void SquadmakerSpawn( CBaseMonster@ squad, CBaseEntity@ entity ) // disable-line W118
    {
        if( entity is null )
            return;

        auto ckv = squad.GetCustomKeyvalues();

        // Get squadmaker custom keyvalues and pass them to childs
        {
            auto@ customKeyValues = CustomKeyValues::GetCustomKeyvalues();
            const uint length = customKeyValues.length();

            for( uint ui = 0; ui < length; ui++ )
            {
                const CustomKeyValues@ copyKeyvalues = customKeyValues[ui];
                copyKeyvalues.CopyOver( ckv, entity );
            }
        }

        EntityOverriden::Register( entity, cast<CBaseMonster@>(entity) );

        // Swap a specific squadmaker to a random location.
        if( ckv.GetKeyvalue( "$i_randomize_squad" ).GetInteger() == 1 )
        {
            if( squad !is null || !g_EntityFuncs.IsValidEntity( squad.pev.owner ) )
            {
                if( g_Logger.get() !is null && g_Logger.get().error.active )
                    g_Logger.get().error( "Failed to swap squad at {} Null squadmaker", { entity.pev.origin.ToString() } );
                return;
            }

            CBaseEntity@ owner_spot = g_EntityFuncs.Instance( squad.pev.owner );

            if( owner_spot is null )
            {
                if( g_Logger.get() !is null && g_Logger.get().error.active )
                    g_Logger.get().error( "Failed to swap squad at {} Null squadmaker's owner (randomizer entity)", { entity.pev.origin.ToString() } );
                return;
            }

            owner_spot.Use( null, null, USE_TOGGLE ); // Do not change USE_TYPE input.
        }
    }
}
