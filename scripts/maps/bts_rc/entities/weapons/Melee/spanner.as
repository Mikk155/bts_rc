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

/*
*   Author: AraseFiq
*   Idea from RaptorSKA, Mikk155 and FaLco
*/

final class ASWeaponSpannerConfig : ASWeaponConfig
{
    const string& GetName() const override
    {
        return "weapon_bts_spanner";
    }

    const string& get_player_model() override
    {
        return "models/bts_rc/weapons/p_spanner.mdl";
    }

    const string& get_world_model() override
    {
        return "models/bts_rc/weapons/w_spanner.mdl";
    }

    const string& get_view_model() override
    {
        return "models/bts_rc/weapons/v_spanner.mdl";
    }

    const string& get_animation_extension() override
    {
        return "crowbar";
    }

    const uint8 get_animation_draw() override
    {
        return WeaponSpannerAnim::Draw;
    }

    void Precache() override
    {
        g_SoundSystem.PrecacheSound( "weapons/cbar_miss1.wav" );
        g_SoundSystem.PrecacheSound( "weapons/cbar_hitbod1.wav" );
        g_SoundSystem.PrecacheSound( "weapons/cbar_hitbod2.wav" );
        g_SoundSystem.PrecacheSound( "weapons/cbar_hitbod3.wav" );
        g_SoundSystem.PrecacheSound( "buttons/button3.wav" );
        g_SoundSystem.PrecacheSound( "buttons/button10.wav" );
        g_SoundSystem.PrecacheSound( "weapons/cbar_hit1.wav" );
        g_SoundSystem.PrecacheSound( "weapons/cbar_hit2.wav" );
        ASWeaponConfig::Precache();
    }
}

ASWeaponSpannerConfig gpWeaponSpannerConfig;

enum WeaponSpannerAnim
{
    Idle = 0,
    Attack1,
    Attack2,
    Use,
    Draw,
    Holster
};

// ---- Turret repair (alt attack, Maintenance role only) ----
float SP_REPAIR_DISTANCE = 72.0f;  // reach of the alt attack
float SP_REPAIR_COOLDOWN = 0.6f;   // delay between repair swings
float SP_REPAIR_FRACTION = 0.25f;  // fraction of max health restored per swing
int   SP_REPAIR_BAR_SEGMENTS = 16; // HUD bar length

class weapon_bts_spanner : BTS_MeleeWeapon // disable-line W120
{
    ASWeaponConfig@ get_config() override
    {
        return @gpWeaponSpannerConfig;
    }

    float Idle() override
    {
        PlayAnim( WeaponSpannerAnim::Idle );
        return 2.0f;
    }

    void Attack( CBasePlayer@ player, AttackType type ) override
    {
        switch( type )
        {
            case AttackType::Tertiary:
                return;
            case AttackType::Secondary:
                RepairAttack( player );
                return;
        }

        TraceResult tr;
        CBaseEntity@ hit = null;

        bool miss = this.Hit( tr, type, hit, false );

        bool isTrainedPersonal = util::IsTrainedPersonal( player );

        this.SetCooldown( isTrainedPersonal, miss, type );

        if( miss )
        {
            switch( ( m_iSwing++ ) % 2 )
            {
                case 0:
                {
                    PlayAnim( WeaponSpannerAnim::Attack1, PLAYER_ANIM::PLAYER_ATTACK1 );
                    break;
                }
                case 1:
                {
                    PlayAnim( WeaponSpannerAnim::Attack2, PLAYER_ANIM::PLAYER_ATTACK1 );
                    break;
                }
            }

            PlaySound( "weapons/cbar_miss1.wav" );
        }
        else
        {
            switch( ( m_iSwing++ ) % 2 )
            {
                case 0:
                {
                    PlayAnim( WeaponSpannerAnim::Attack1, PLAYER_ANIM::PLAYER_ATTACK1 );
                    break;
                }
                case 1:
                {
                    PlayAnim( WeaponSpannerAnim::Attack2, PLAYER_ANIM::PLAYER_ATTACK1 );
                    break;
                }
            }

            weapons::TraceEffects(tr);

            if( this.IsFlesh( hit ) )
            {
                switch( RandomUint( 2 ) )
                {
                    case 0:
                    {
                        PlaySound( "weapons/cbar_hitbod1.wav" );
                        break;
                    }
                    case 1:
                    {
                        PlaySound( "weapons/cbar_hitbod2.wav" );
                        break;
                    }
                    case 2:
                    {
                        PlaySound( "weapons/cbar_hitbod3.wav" );
                        break;
                    }
                }
            }
            else if( this.IsBrush( hit ) )
            {
                switch( RandomUint( 1 ) )
                {
                    case 0:
                    {
                        PlaySound( "weapons/cbar_hit1.wav" );
                        break;
                    }
                    case 1:
                    {
                        PlaySound( "weapons/cbar_hit2.wav" );
                        break;
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------
    //  Turret repair
    // ------------------------------------------------------------------

    bool IsTurret( CBaseEntity@ entity )
    {
        if( entity is null || !entity.IsAlive() )
            return false;

        string classname = entity.GetClassname();

        // return ( classname == "monster_sentry" || classname == "monster_turret" || classname == "monster_miniturret" );

	return ( classname == "monster_sentry" );
    }

    void RepairHud( const string&in text, float hold, int r = 255, int g = 255, int b = 255 )
    {
        CBasePlayer@ player = this.owner;

        if( player is null )
            return;

        HUDTextParams params;
            params.x = -1;
            params.y = 0.8;
            params.effect = 0;
            params.r1 = r;
            params.g1 = g;
            params.b1 = b;
            params.a1 = 255;
            params.fadeinTime = 0;
            params.fadeoutTime = 0;
            params.holdTime = hold;
            params.channel = 3;
        g_PlayerFuncs.HudMessage( player, params, text );
    }

    // Alt attack: restore health on a friendly turret/sentry. Maintenance role only.
    void RepairAttack( CBasePlayer@ player )
    {
        TraceResult tr;
        Math.MakeVectors( player.pev.v_angle );
        Vector vecSrc = player.GetGunPosition();
        Vector vecEnd = vecSrc + g_Engine.v_forward * SP_REPAIR_DISTANCE;

        g_Utility.TraceLine( vecSrc, vecEnd, dont_ignore_monsters, player.edict(), tr );

        if( tr.flFraction >= 1.0f )
            g_Utility.TraceHull( vecSrc, vecEnd, dont_ignore_monsters, head_hull, player.edict(), tr );

        CBaseEntity@ hit = null;

        if( tr.pHit !is null )
            @hit = g_EntityFuncs.Instance( tr.pHit );

        // Not aiming at a turret: nothing happens
        if( !IsTurret( hit ) )
            return;

        weapons::SetCooldown( self, player, SP_REPAIR_COOLDOWN );

        if( util::GetClass( player ) != Classification::Maintenance )
        {
            RepairHud( "ONLY MAINTENANCE CAN REPAIR TURRETS", 1.5f, 255, 50, 50 );
            this.PlaySound( "buttons/button10.wav" );
            return;
        }

        // Don't patch up a turret that is shooting at us
        if( hit.IRelationship( player ) != R_AL )
        {
            RepairHud( "THIS TURRET IS HOSTILE", 1.5f, 255, 50, 50 );
            this.PlaySound( "buttons/button10.wav" );
            return;
        }

        float maxHealth = hit.pev.max_health;

        if( maxHealth <= 0.0f || hit.pev.health >= maxHealth )
        {
            RepairHud( "TURRET AT FULL HEALTH", 1.0f, 0, 255, 0 );
            this.PlaySound( "buttons/button10.wav" );
            return;
        }

        hit.pev.health = Math.min( maxHealth, hit.pev.health + Math.max( 1.0f, maxHealth * SP_REPAIR_FRACTION ) );

        PlayAnim( WeaponSpannerAnim::Use, PLAYER_ANIM::PLAYER_ATTACK1 );
        weapons::TraceEffects( tr );
        this.PlaySound( ( RandomUint(1) == 0 ? "weapons/cbar_hit1.wav" : "weapons/cbar_hit2.wav" ) );

        int filled = int( ( hit.pev.health / maxHealth ) * SP_REPAIR_BAR_SEGMENTS );
        string bar = "";

        for( int i = 0; i < SP_REPAIR_BAR_SEGMENTS; i++ )
            bar += ( i < filled ? "|" : "." );

        int percent = int( ( hit.pev.health / maxHealth ) * 100.0f );

        if( hit.pev.health >= maxHealth )
        {
            RepairHud( "REPAIRED: [" + bar + "] 100%", 1.5f, 0, 255, 0 );
            this.PlaySound( "buttons/button3.wav" );
        }
        else
        {
            RepairHud( "REPAIRING: [" + bar + "] " + percent + "%", 1.0f, RGBA_SVENCOOP_HUD.r, RGBA_SVENCOOP_HUD.g, RGBA_SVENCOOP_HUD.b );
        }
    }
}
