/**
*   Copyright (c) 2026 Mikk155 and contributors of bts_rc
*
*   Permission is hereby granted, free of charge, to any person obtaining a copy
*   of this software to use, copy, modify, merge, publish, distribute, sublicense,
*   and/or sell copies of the Software under the following conditions:
*
*   A reference to the original project must be included in all copies or substantial
*   portions of the Software. This must include, at minimum, a URL to:
*   https://github.com/Mikk155/bts_rc
*
*   The above copyright notice and this permission notice shall be included in all
*   copies of the Software when distributed as a whole.
*
*   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
**/

namespace util
{
    /// Is the player wearing a Hazard suit?
    bool IsHazard(CBaseEntity @player)
    {
        auto character = GetCharacter(player);
        return (character !is null && character.IsHazard);
    }

    /// Is the player wearing a HEV suit?
    bool IsHEV(CBaseEntity @player)
    {
        auto character = GetCharacter(player);
        return (character !is null && character.IsHEV);
    }

    /// Is the player a weapon-trained personal? (recoil and cones of fire of every weapon)
    /// Decided by the role of the player: Security and Operative are trained, wearing a HEV / Hazard suit doesn't change it.
    bool IsTrainedPersonal(CBaseEntity @player)
    {
        if (player is null)
            return false;

        // Testing override set by the "bts_rc class trained" command, cleared whenever the class changes
        dictionary @data = player.GetUserData();

        if (data !is null)
        {
            bool forced;

            if (data.get("trained_personal", forced))
                return forced;
        }

        const Classification role = GetBaseClass(player);

        return (role == Classification::Security || role == Classification::Operative);
    }

    /// Get the player class
    const Classification GetClass(CBasePlayer @player)
    {
        if (player !is null)
        {
            auto character = GetCharacter(player);

            if (character !is null)
            {
                return character.Classify;
            }
        }

        return Classification::Unset;
    }

    /// Get the player class
    const Classification GetClass(CBaseEntity @player)
    {
        return GetClass(cast<CBasePlayer @>(player));
    }

    /// Get the role of the player. Same as GetClass, except a player wearing a HEV / Hazard suit
    /// gives the role he had before putting it on (a Scientist in a HEV suit is still a Scientist).
    const Classification GetBaseClass(CBasePlayer @player)
    {
        if (player !is null)
        {
            dictionary @data = player.GetUserData();

            if (data !is null && data.exists("base_class"))
                return Classification(int(data["base_class"]));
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
