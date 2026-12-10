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
    HookReturnCode MonsterKilled( CBaseMonster@ monster, CBaseEntity@ attacker, int gib )
    {
        if( monster is null )
            return HOOK_CONTINUE;

        bool gibbed = ( gib == GIB_ALWAYS || ( gib != GIB_NEVER && monster.pev.health < -40 ) );

        uint length = EntityOverriden::gpEntityOverriden.length();

        for( uint ui = 0; ui < length; ui++ )
        {
            EntityOverriden@ overrider = EntityOverriden::gpEntityOverriden[ui];

            int index;

            if( overrider !is null && overrider.Find( monster, index, void ) )
            {
                if( overrider.CheckFlags( overrider.Killed( index, monster, attacker, gibbed ), index ) )
                    break;
            }
        }

        dictionary@ data = monster.GetUserData();

        if( gpDeathDrop !is null )
            gpDeathDrop.Create( monster );

        if( gpBloodPuddle !is null )
            gpBloodPuddle.Create( monster, gib );

        if( gpZombieUncrab !is null && gpZombieUncrab.IsValid( monster ) )
            gpZombieUncrab.Create( monster, attacker, gib, data );

        return HOOK_CONTINUE;
    }
}
