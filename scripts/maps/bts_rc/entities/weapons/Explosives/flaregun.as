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

// -TODO inherit this config from default flare or opposite
final class ASWeaponFlareGunConfig : ASWeaponConfig, ASMFlareConfig
{
    const string& GetName() const override
    {
        return "weapon_bts_flaregun";
    }

    const string& get_player_model() override
    {
        return "models/bts_rc/weapons/p_flaregun.mdl";
    }

    const string& get_world_model() override
    {
        return "models/bts_rc/weapons/w_flaregun.mdl";
    }

    const string& get_view_model() override
    {
        return "models/bts_rc/weapons/v_flaregun.mdl";
    }

    const string& get_animation_extension() override
    {
        return "python";
    }

    const string& get_primary_ammo() override
    {
        return "Trip Mine";
    }

    const string& get_primary_ammoentity() override
    {
        return "weapon_bts_flare";
    }

    const uint8 get_animation_draw() override
    {
        return WeaponFlareGunAnim::Draw;
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Weapon config",
            "description": "weapon-related gameplay modifiers.",
            "allOf":
            [
                "ASWeaponConfig",
                "ASMFlareConfigSchema"
            ]
        }""";
    }

    bool Register( meta_api::json::v2::json@ json ) override
    {
        flare_register(json);
        return ASWeaponConfig::Register( json );
    }
}

ASWeaponFlareGunConfig gpWeaponFlareGunConfig;

enum WeaponFlareGunAnim
{
    Idle1 = 0,
    Fidget,
    Shoot,
    Reload,
    Holster,
    Draw,
    Idle2,
    Idle3
};

class weapon_bts_flaregun : BTS_FireWeapon
{
    ASWeaponConfig@ get_config() override
    {
        return @gpWeaponFlareGunConfig;
    }

    void Spawn() override
    {
        BTS_FireWeapon::Spawn();
    }

    bool AddAmmo( CBaseEntity@ other )
    {
        // -TODO Call to PickupObject when globalized
        // Play "bts_rc/weapons/flare_pickup.wav" or remove from precaches and mega
        if( other !is null && other.GiveAmmo( 1, gpWeaponFlareGunConfig.primary_ammo, gpWeaponFlareGunConfig.primary_maxammo ) != -1 )
            return true;
        return false;
    }

    void Attack( CBasePlayer@ player, AttackType type ) override
    {
        switch( type )
        {
            case AttackType::Tertiary:
            case AttackType::Secondary:
                return;
        }

        this.SetCooldown( util::IsTrainedPersonal( this.owner ), type );

        if( player.pev.waterlevel == WATERLEVEL_HEAD || self.m_iClip <= 0 )
        {
            self.PlayEmptySound();
            return;
        }

        player.m_iWeaponVolume = NORMAL_GUN_VOLUME;
        player.m_iWeaponFlash = BRIGHT_GUN_FLASH;

        player.m_iExtraSoundTypes = bits_SOUND_DANGER;
        player.m_flStopExtraSoundTime = g_Engine.time + 0.2f;

        --self.m_iClip;

        player.pev.effects |= EF_MUZZLEFLASH;
        pev.effects |= EF_MUZZLEFLASH;

        Math.MakeVectors( player.pev.v_angle + player.pev.punchangle );
        Vector offset = Vector( 16.0f, 6.0f, -2.0f );
        Vector vecSrc = player.GetGunPosition() + g_Engine.v_forward * offset.x + g_Engine.v_right * offset.y + g_Engine.v_up * offset.z;
        Vector vecVelocity = g_Engine.v_forward * gpWeaponFlareGunConfig.primary_distance;

        auto flare = gpWeaponFlareGunConfig.flare_create( player, vecSrc, vecVelocity );

        if( flare !is null )
        {
            // Player aiming direction - offset to rotate it
            flare.pev.angles = player.pev.angles;
            flare.pev.angles.z -= 90;
            flare.pev.angles.y -= 90;
        }

        PlayAnim( WeaponFlareGunAnim::Shoot, PLAYER_ANIM::PLAYER_ATTACK1 );
        PlaySound( "bts_rc/weapons/flaregun_shot1.wav", Math.RandomFloat( 0.95f, 1.0f ), 93 + Math.RandomLong( 0, 15 ), ATTN_NORM, CHAN_WEAPON );

        player.pev.punchangle.x = Math.RandomFloat( -2.0f, -3.0f );

        CheckDepletedAmmo( self.m_iPrimaryAmmoType );

        self.m_flTimeWeaponIdle = g_Engine.time + 5.0f;
    }

    float Idle() override
    {
        self.ResetEmptySound();
        this.owner.GetAutoaimVector( AUTOAIM_10DEGREES );

        float flRand = Math.RandomFloat( 0.0f, 1.0f );
        if( flRand <= 0.5f )
        {
            PlayAnim( WeaponFlareGunAnim::Idle1 );
            return 2.33f;
        }
        else if( flRand <= 0.7f )
        {
            PlayAnim( WeaponFlareGunAnim::Idle2 );
            return 2.0f;
        }
        else if( flRand <= 0.9f )
        {
            PlayAnim( WeaponFlareGunAnim::Idle3 );
            return 2.93f;
        }
        else
        {
            PlayAnim( WeaponFlareGunAnim::Fidget );
            return 5.66f;
        }
    }
}
