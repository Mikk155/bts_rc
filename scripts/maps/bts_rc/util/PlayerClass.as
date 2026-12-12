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

namespace util
{
    /// Is the player wearing a Hazard suit?
    bool IsHazard( CBaseEntity@ player )
    {
        auto character = GetCharacter(player);
        return ( character !is null && character.IsHazard );
    }

    /// Is the player wearing a HEV suit?
    bool IsHEV( CBaseEntity@ player )
    {
        auto character = GetCharacter(player);
        return ( character !is null && character.IsHEV );
    }

    /// Is this role a weapon-trained one?
    bool IsTrainedClass( const Classification&in classify )
    {
        return ( classify == Classification::Security || classify == Classification::Operative );
    }

    /// Is the player a weapon-trained personal? Based on the role of the player (the one behind a HEV / Hazard suit)
    bool IsTrainedPersonal( CBaseEntity@ player )
    {
        if( player is null )
            return false;

        dictionary@ data = player.GetUserData();

        // Forced by the "trained" test command
        bool forced;

        if( data !is null && data.get( "trained_override", forced ) )
            return forced;

        return IsTrainedClass( GetBaseClass( player ) );
    }

    /// Get the player class
    const Classification GetClass( CBasePlayer@ player )
    {
        if( player !is null )
        {
            auto character = GetCharacter(player);

            if( character !is null )
            {
                return character.Classify;
            }
        }

        return Classification::Unset;
    }

    /// Get the player class
    const Classification GetClass( CBaseEntity@ player )
    {
        return GetClass( cast<CBasePlayer@>(player) );
    }

    /// Get the role of the player. Same as GetClass, except a player wearing a HEV / Hazard suit
    /// gives the role he had before putting it on (a Scientist in a HEV suit is still a Scientist).
    const Classification GetBaseClass( CBasePlayer @player )
    {
        if( player !is null )
        {
            int baseClass;
            dictionary @data = player.GetUserData();

            if( data !is null && data.get( "base_class", baseClass ) )
                return Classification( baseClass );
        }

        return GetClass(player);
    }

    /// Get the role of the player. Same as GetClass, except a player wearing a HEV / Hazard suit
    /// gives the role he had before putting it on (a Scientist in a HEV suit is still a Scientist).
    const Classification GetBaseClass(CBaseEntity @player)
    {
        return GetBaseClass(cast<CBasePlayer @>(player));
    }
}
