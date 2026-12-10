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

namespace weapons
{
    bool Deploy( CBasePlayerWeapon@ weapon, CBasePlayer@ player, ASWeaponConfig@ config )
    {
        if( weapon is null || player is null || config is null )
            return false;

        player.pev.viewmodel = config.view_model;
        player.pev.weaponmodel = config.player_model;

        player.set_m_szAnimExtension( config.animation_extension );

        weapon.SendWeaponAnim( config.animation_draw, 0, config.WeaponBody( player, weapon, GetCharacter(player) ) );

        SetCooldown( weapon, player, config.deploy_time );

        player.SetAnimation( PLAYER_ANIM::PLAYER_DEPLOY );

        return true;
    }
}
