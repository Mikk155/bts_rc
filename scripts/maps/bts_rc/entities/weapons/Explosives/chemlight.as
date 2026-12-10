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

final class ASWeaponChemlightConfig : ASWeaponConfig, ASMChemlightConfig, IPickable
{
    const string& GetName() const override
    {
        return "weapon_bts_chemlight";
    }

    const string& get_player_model() override
    {
        return "models/bts_rc/weapons/p_chemlight.mdl";
    }

    const string& get_world_model() override
    {
        return "models/bts_rc/weapons/w_chemlight.mdl";
    }

    const string& get_view_model() override
    {
        return "models/bts_rc/weapons/v_chemlight.mdl";
    }

    const string& get_animation_extension() override
    {
        return "gren";
    }

    const string& get_primary_ammo() override
    {
        return "Satchel";
    }

    const string& get_primary_ammoentity() override
    {
        return "weapon_bts_chemlight";
    }

    const int get_flags() property override
    {
        return ( ASWeaponConfig::get_flags() | ITEM_FLAG_EXHAUSTIBLE );
    }

    const uint8 get_animation_draw() override
    {
        return WeaponChemlightAnim::Draw;
    }

    const uint8 get_hands_group() override
    {
        return 0;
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
                "ASMChemlightConfigSchema"
            ]
        }""";
    }

    bool Register( meta_api::json::v2::json@ json ) override
    {
        chemlight_register(json);
        return ASWeaponConfig::Register( json );
    }

    bool PickableIsValid( CBasePlayer@ player, CBaseEntity@ pickable ) override
    {
        if( pickable is null )
            return false;

        ASChemlight@ chemlight = cast<ASChemlight@>( CastToScriptClass( pickable ) );

        // Only chemlights that are still lit can be picked back up.
        return ( chemlight !is null && g_Engine.time <= pickable.pev.dmgtime );
    }

    void PickableDrop( CBasePlayer@ player, Entity@ pickable ) override
    {
        if( !pickable.Valid )
            return;

        // Give the chemlight back the physics it had before HitFloor.
        g_EntityFuncs.SetSize( pickable.toEntvars, g_vecZero, g_vecZero );

        pickable.toEntvars.solid = SOLID::SOLID_BBOX;
        pickable.toEntvars.movetype = MOVETYPE::MOVETYPE_BOUNCE;
    }

    void PickablePickup( CBasePlayer@ player, CBaseEntity@ pickable ) override
    {
        pickable.pev.angles.x = 0;
        pickable.pev.angles.z = 0;
        pickable.pev.angles.y = 90;
    }

    void PickableHold( CBasePlayer@ player, Entity@ pickable ) override {}

    bool PickableCanThrow( CBasePlayer@ player, Entity@ pickable ) override
    {
        return true;
    }

    float PickableThrowForce( CBasePlayer@ player, Entity@ pickable ) override
    {
        if( pickable.Valid )
        {
            pickable.toEntvars.gravity = this.chemlight_gravity;
            pickable.toEntvars.friction = 0.6f;
        }

        return this.primary_distance;
    }
}

ASWeaponChemlightConfig gpWeaponChemlightConfig;

enum WeaponChemlightAnim
{
    Idle = 0,
    PullPin,
    Throw,
    Draw,
    Toss,
    PullHold,
    Hold
};

class weapon_bts_chemlight : BTS_ThrowableWeapon // disable-line W120
{
    ASWeaponConfig@ get_config() override
    {
        return @gpWeaponChemlightConfig;
    }

    private ASChemlight@ m_ChemlightOnHold;

    bool Deploy() override
    {
        PlaySound( "bts_rc/weapons/flare_deploy.wav", 0.6f, PITCH_NORM, ATTN_NORM, CHAN_ITEM );
        return BTS_ThrowableWeapon::Deploy();
    }

    void DropHoldingChemlight()
    {
        if( this.m_ChemlightOnHold !is null )
        {
            this.owner.m_rgAmmo( self.m_iPrimaryAmmoType, this.owner.m_rgAmmo( self.m_iPrimaryAmmoType ) - 1 );
            this.m_ChemlightOnHold.self.pev.effects &= ~EF_NODRAW;
            this.m_ChemlightOnHold.self.pev.velocity.z = -90;
            this.m_ChemlightOnHold.self.pev.movetype = MOVETYPE_TOSS;
            @this.m_ChemlightOnHold = null;
        }
    }

    void Holster( int skiplocal = 0 ) override
    {
        this.DropHoldingChemlight();
        BTS_ThrowableWeapon::Holster( skiplocal );
    }

    void Attack( CBasePlayer@ player, AttackType type ) override
    {
        this.DropHoldingChemlight();

        switch( type )
        {
            case AttackType::Primary:
            {
                if( this.ThrowStart( type, 0.83 ) )
                {
                    PlayAnim( WeaponChemlightAnim::PullPin );
                }
                break;
            }
            case AttackType::Secondary:
            {
                if( this.ThrowStart( type, 1.0 ) )
                {
                    PlayAnim( WeaponChemlightAnim::PullPin );
                }
                break;
            }
            case AttackType::Tertiary:
            {
                if( this.ThrowStart( type, 0.83 ) )
                {
                    PlayAnim( WeaponChemlightAnim::PullHold );
                }
                break;
            }
        }
    }

    void ThrowCreate( const Vector&in source, const Vector&in velocity ) override
    {
        gpWeaponChemlightConfig.chemlight_create( this.owner, source, velocity );
    }

    float ThrowEnd( AttackType&in type, const Vector&in source, const Vector&in velocity ) override
    {
        PlaySound( ( RandomUint( 1 ) == 0 ? "bts_rc/weapons/grenade_throw1.wav" : "bts_rc/weapons/grenade_throw2.wav" ), 1.0f, PITCH_NORM, ATTN_NORM, CHAN_ITEM );

        switch( type )
        {
            case AttackType::Primary:
            {
                PlayAnim( WeaponChemlightAnim::Throw, PLAYER_ANIM::PLAYER_ATTACK1 );
                break;
            }
            case AttackType::Secondary:
            {
                PlayAnim( WeaponChemlightAnim::Toss, PLAYER_ANIM::PLAYER_ATTACK1 );
                break;
            }
        }

        ThrowCreate( source, velocity );

        return 0.2;
    }

    void ItemPreFrame() override
    {
        if( this.m_ChemlightOnHold !is null )
        {
            Vector origin;
            g_EngineFuncs.GetAttachment( this.owner.edict(), 1, origin, void );
            g_EntityFuncs.SetOrigin( this.m_ChemlightOnHold.self, origin );
            this.m_ChemlightOnHold.self.pev.effects |= EF_NODRAW;
            return;
        }

        if( this.m_ChemlightOnHold !is null )
        {
            Vector origin;
            g_EngineFuncs.GetAttachment( this.owner.edict(), 1, origin, void );
            g_EntityFuncs.SetOrigin( this.m_ChemlightOnHold.self, origin );
            this.m_ChemlightOnHold.self.pev.effects |= EF_NODRAW;
            return;
        }

        BTS_ThrowableWeapon::ItemPreFrame();
    }

    float Idle() override
    {
        if( this.m_ChemlightOnHold !is null )
        {
           PlayAnim( WeaponChemlightAnim::Hold );
        }
        else
        {
            PlayAnim( WeaponChemlightAnim::Idle );
        }

        return Math.RandomFloat( 5.0f, 7.0f );
    }
}
