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
    HookReturnCode PlayerCollect( CBaseEntity@ pickup, CBaseEntity@ other )
    {
        if( pickup is null || other is null || gpDynamicEquipment.Locked )
            return HOOK_CONTINUE;

        auto player = cast<CBasePlayer@>(other);

        CBasePlayerWeapon@ weapon = cast<CBasePlayerWeapon@>(pickup);

        if( player is null || weapon is null )
            return HOOK_CONTINUE;

        ASWeaponConfig@ weaponConfig = g_WeaponsConfig.GetContext( weapon.GetClassname() );

        // We assume weaponConfig is not null.
        // If it is null then is a third party weapon.
        // the map is not designed to have other weapons than ours.
        // I don't have time to redesign this nor i care.
        if( weaponConfig is null )
        {
            player.RemovePlayerItem( weapon );
            return HOOK_CONTINUE;
        }

        int primaryAmmo = g_PlayerFuncs.GetAmmoIndex( weapon.pszAmmo1() );
        if( primaryAmmo != WEAPON_NOCLIP )
            player.SetMaxAmmo( primaryAmmo, weaponConfig.primary_maxammo );

        int secondaryAmmo = g_PlayerFuncs.GetAmmoIndex( weapon.pszAmmo2() );
        if( secondaryAmmo != WEAPON_NOCLIP )
            player.SetMaxAmmo( secondaryAmmo, weaponConfig.secondary_maxammo );

        if( !weaponConfig.IsCustomWeapon() )
        {
            NetworkMessage message( MSG_ONE, NetworkMessages::WeaponList, player.edict() );
                message.WriteString( weaponConfig.GetName() );
                message.WriteByte( weapon.m_iPrimaryAmmoType );
                message.WriteLong( weaponConfig.primary_maxammo );
                message.WriteByte( weapon.m_iSecondaryAmmoType );
                message.WriteLong( weaponConfig.secondary_maxammo );
                message.WriteByte( weaponConfig.slot );
                message.WriteByte( weaponConfig.position );
                message.WriteShort( weapon.m_iId );
                message.WriteByte( weaponConfig.flags );
            message.End();
        }

        weaponConfig.WeaponEquiped( player, weapon, GetCharacter( player ) );

        return HOOK_CONTINUE;
    }
}
