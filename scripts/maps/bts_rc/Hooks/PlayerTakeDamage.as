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
    HookReturnCode PlayerTakeDamage( DamageInfo@ info )
    {
        util::Trace::Fix();

        if( info.pVictim is null )
            return HOOK_CONTINUE;

        auto player = cast<CBasePlayer@>( info.pVictim );

        if( player is null )
            return HOOK_CONTINUE;

        env_flame::IgniteCheck( info );

        auto character = GetCharacter(player);

        if( character is null )
            return HOOK_CONTINUE;

        character.TakeDamage( player, @info );

//        if( info.flDamage > 0 && ( info.pAttacker is null || info.pAttacker is player || info.pAttacker.IRelationship( player ) != R_AL ) )
        // If hitting allies and they scream is annoying uncomment the above and remove the below.
        if( info.flDamage > 0 )
        {
            CVoices@ voices = character.Voices;

            if( voices !is null && voices.takedamage !is null )
                voices.takedamage.PlaySound( player );
        }

        return HOOK_CONTINUE;
    }
}
