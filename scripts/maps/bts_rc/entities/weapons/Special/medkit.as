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

/*
*   Author: mikk
*/

enum WeaponMedkitAnim
{
    Idle = 0,
    LongIdle,
    LongUse,
    ShortUse,
    Holster,
    Draw,
    Heal,
    IDK
};

final class ASWeaponMedkitConfig : ASWeaponConfig
{
    const string& GetName() const override {
        return "weapon_medkit";
    }

    const string& get_view_model() override {
        return "models/bts_rc/weapons/v_medkit.mdl";
    }

    const string& get_player_model() override {
        return "models/hlclassic/p_medkit.mdl";
    }

    const uint8 get_animation_draw() override {
        return WeaponMedkitAnim::Draw;
    }

    const string& get_animation_extension() override {
        return "trip";
    }

    const bool IsCustomWeapon() override
    {
        return false;
    }

    void WeaponEquiped( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        ASWeaponConfig::WeaponEquiped( player, weapon, character );

        if( this.health_ammo_index == -1 )
            this.health_ammo_index = weapon.m_iPrimaryAmmoType;

        dictionary@ data = player.GetUserData();

        if( !data.exists( "medkit_ammo" ) )
        {
            data[ "medkit_ammo" ] = player.m_rgAmmo( this.health_ammo_index );
        }
    }

    int health_ammo_index = -1;

    void MedkitAmmoCap( CBasePlayer@ player, dictionary@ data )
    {
        int ammo;

        if( data.get( "medkit_ammo", ammo ) )
        {
            int curAmmo = player.m_rgAmmo( this.health_ammo_index );

            if( curAmmo == ammo + 5 )
            {
                curAmmo = ammo;
            }

            data[ "medkit_ammo" ] = curAmmo;

            player.m_rgAmmo( this.health_ammo_index, curAmmo );
        }
    }

    void WeaponDeploy( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        ASWeaponConfig::WeaponDeploy( player, weapon, character );
        weapons::Deploy( weapon, player, gpWeaponMedkitConfig );
    }

    void WeaponPrimaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        weapon.PrimaryAttack();

        if( player.pev.weaponanim == WeaponMedkitAnim::Idle )
            g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, "items/medshotno1.wav", 1.0f, ATTN_NORM );

        weapons::SetCooldown( weapon, player, this.GetCooldown( false, AttackType::Primary ) );
    }

    // Reviving is open to everybody up to "revive_max_difficulty" (for now its Storymode, Relaxed & Punished).
    // Above it only Scientists can revive.
    // The role is the base role, so a Scientist wearing a HEV / Hazard suit is still a Scientist.
    bool CanRevive( CBasePlayer@ player )
    {
        if( int( Difficulty::Level() ) <= this.revive_max_difficulty )
            return true;

        return ( util::GetBaseClass( player ) == Classification::Scientist );
    }

    void WeaponSecondaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        if( !this.CanRevive( player ) )
        {
            // Not calling the vanilla secondary attack, the cooldown also keeps the weapon from running it by itself
            g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, "items/medshotno1.wav", 1.0f, ATTN_NORM );
            g_PlayerFuncs.ClientPrint( player, HUD_PRINTCENTER, "Only scientists can revive on this difficulty\n" );
            weapons::SetCooldown( weapon, player, this.GetCooldown( false, AttackType::Secondary ) );
            return;
        }

        weapon.SecondaryAttack();
        weapons::SetCooldown( weapon, player, this.GetCooldown( false, AttackType::Secondary ) );
    }

    void WeaponTertiaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        weapons::SetCooldown( weapon, player, this.GetCooldown( false, AttackType::Tertiary ) );

        int iAmmoLeft = player.m_rgAmmo( weapon.m_iPrimaryAmmoType );

        float flMissingHP = player.pev.max_health - player.pev.health;

        if( iAmmoLeft <= 0 || flMissingHP <= 0 )
        {
            g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, "items/medshotno1.wav", 1.0f, ATTN_NORM );
            return;
        }

        // Clamp desired heal to missing HP
        float flDesiredHealHP = Math.min( this.health_gain, flMissingHP );

        // Convert HP → ammo (3 ammo per 1 HP)
        float flAmmoNeeded = ( flDesiredHealHP / this.health_gain ) * float( health_cost );

        // Clamp by available ammo
        float flAmmoUsed = Math.min( flAmmoNeeded, float( iAmmoLeft ) );

        // Convert back ammo → actual heal
        float flHealAmount = ( flAmmoUsed / float( health_cost ) ) * this.health_gain;

        // Apply same diminishing behavior as normal heal
        if( iAmmoLeft <= health_ammount * 0.75f )
            flHealAmount = Math.min( health_ammount * 0.2f, flHealAmount );
        else if( iAmmoLeft < health_ammount * 1.5f )
            flHealAmount = Math.min( health_ammount * 0.2f, flHealAmount );
        else if( iAmmoLeft < health_ammount * 6 )
            flHealAmount = Math.min( health_ammount * 0.5f, flHealAmount );

        flHealAmount = int( Math.Ceil( flHealAmount ) );
        flAmmoUsed = int( Math.Ceil( ( flHealAmount / this.health_gain ) * health_cost ) );

        if( flHealAmount <= 0 || flAmmoUsed <= 0 )
            return;

        // Execute heal
        player.SetAnimation( PLAYER_ATTACK1 );
        weapon.SendWeaponAnim( WeaponMedkitAnim::Heal, 0, this.WeaponBody( player, weapon, character ) );

        player.TakeHealth( flHealAmount, DMG_MEDKITHEAL );
        player.m_rgAmmo( weapon.m_iPrimaryAmmoType, iAmmoLeft - int( flAmmoUsed ) );

        int pitch = Math.RandomLong( 50, 60 );

        if( iAmmoLeft < health_ammount * 13 )
            pitch += int( float( iAmmoLeft ) / 1.25f );

        g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "items/medshot4.wav", 1.0f, ATTN_NORM, 0, pitch );
    }

    float health_ammount;
    float health_gain;
    float health_cost;
    // Highest difficulty (0-5, 2 is Medium) where any role can revive. Above it only Scientists can
    int revive_max_difficulty = 2;

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Weapon configuration",
            "description": "Control medkit configuration",
            "allOf":
            [
                "ASWeaponConfig"
            ],
            "properties":
            {
                "health_ammount":
                {
                    "type": "integer",
                    "description": "Ammount of health to heal"
                },
                "health_gain":
                {
                    "type": "integer"
                },
                "health_cost":
                {
                    "type": "integer"
                },
                "revive_max_difficulty":
                {
                    "type": "integer",
                    "minimum": 0,
                    "maximum": 5,
                    "description": "Highest difficulty where any role can revive with the secondary attack. Above it only Scientists can. 2 is Medium."
                }
            }
        }""";
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.health_ammount = config.ValueOrDefault( "health_ammount", 10, false, false );
        this.health_gain = config.ValueOrDefault( "health_gain", 10, false, false );
        this.health_cost = config.ValueOrDefault( "health_cost", 30, false, false );
        this.revive_max_difficulty = config.ValueOrDefault( "revive_max_difficulty", this.revive_max_difficulty, false, false );

        return ASWeaponConfig::Register( config );
    }
}

ASWeaponMedkitConfig gpWeaponMedkitConfig;
