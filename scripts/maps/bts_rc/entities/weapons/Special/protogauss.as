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
*   Models: MTB, gamit
*   Textures: Half-Life: Insecure Developer Team
*   Inspired from Half-Life: Insecure Prototype Mk. II Tau Cannon
*/

// Prototype Gauss: hold PRIMARY to charge, release to fire. Hold it too long and it blows up in your hands.
// Fire system based on the Half-Life gauss secondary attack (charge -> beam with reflections -> recoil).

// Prints in the server console the random overcharge time picked on every charge. Set to false once checked
const bool PROTOGAUSS_DEBUG = false;

final class ASWeaponProtoGaussConfig : ASWeaponConfig
{
    const string& GetName() const override
    {
        return "weapon_bts_protogauss";
    }

    const string& get_player_model() override
    {
        return "models/bts_rc/weapons/p_protogauss.mdl";
    }

    const string& get_world_model() override
    {
        return "models/bts_rc/weapons/w_protogauss.mdl";
    }

    const string& get_view_model() override
    {
        return "models/bts_rc/weapons/v_protogauss.mdl";
    }

    const string& get_animation_extension() override
    {
        return "gauss";
    }

    const string& get_primary_ammo() override
    {
        return "uranium";
    }

    const string& get_primary_ammoentity() override
    {
        return "ammo_gaussclip";
    }

    const uint8 get_animation_draw() override
    {
        return WeaponProtoGaussAnim::Draw;
    }

    // The view model has the character hands in bodygroup 0 ("arms", 10 submodels in the usual order). The rest of the weapons use 1.
    const uint8 get_hands_group() override
    {
        return 0;
    }

    // Seconds holding the button until fully charged (full damage)
    float charge_time;
    // Minimum seconds of charging before the beam can be fired. Releasing the button earlier keeps charging until this time,
    // then fires. 0 = fire as soon as the button is released.
    float min_charge_time = 0.6f;
    // Ammo is taken in this many chunks while charging
    int charge_steps;
    // Ammo taken in every chunk
    int charge_step_ammo;
    // Random seconds spent fully charged (electrical noise) before the weapon explodes: min and max
    float overcharge_time_min;
    float overcharge_time_max;
    // sprites/lgtning.spr index, used for the electric arcs
    int lightning;
    // Damage at the center of the explosion when overcharged (the holder always dies, unless HEV)
    int explosion_damage;
    // Radius of the overcharge explosion
    float overcharge_radius = 300.0f;
    // true: the explosion also hurts other players near the holder. false: only the holder (monsters are always hurt)
    bool overcharge_friendly_fire = true;
    // HEV holders get the explosion damage (to everything, the user included) multiplied by this. 1.0 = same as the others
    float overcharge_hev_multiplier = 1.0f;
    // Maximum horizontal speed the recoil can give (a full charge gives this much). It never slows the player down and
    // never pushes him past this speed, so it can't be chained into a speed boost. 0 = no recoil at all.
    float recoil_max_speed = 350.0f;
    // Model indexes used by the explosion
    int explosion_sprite;
    int shockwave_sprite;
    int metal_gibs;

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Weapon configuration",
            "description": "Control prototype gauss configuration",
            "allOf":
            [
                "ASWeaponConfig"
            ],
            "properties":
            {
                "charge_time":
                {
                    "type": "number",
                    "exclusiveMinimum": 0,
                    "description": "Seconds holding the primary attack until fully charged. Damage per shot is primary_damage multiplied by the charge step reached (1 on press, up to charge_steps at full charge)."
                },
                "min_charge_time":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Minimum seconds of charging before the beam fires. Releasing the primary attack earlier keeps charging until this time and then fires. 0 fires as soon as the button is released."
                },
                "charge_steps":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Ammo is taken in this many chunks, evenly spaced along the charge time."
                },
                "charge_step_ammo":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Ammo taken on every charge chunk."
                },
                "overcharge_time_min":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Minimum seconds the weapon stays fully charged (electrical noise) before it explodes and kills the holder."
                },
                "overcharge_time_max":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Maximum seconds the weapon stays fully charged before it explodes. A random time between min and max is picked every charge."
                },
                "explosion_damage":
                {
                    "type": "integer",
                    "minimum": 0,
                    "description": "Damage at the center of the overcharge explosion. It falls off towards overcharge_radius. The holder is always gibbed, unless HEV."
                },
                "overcharge_radius":
                {
                    "type": "number",
                    "exclusiveMinimum": 0,
                    "description": "Radius of the overcharge explosion."
                },
                "overcharge_friendly_fire":
                {
                    "type": "boolean",
                    "description": "true: the overcharge explosion also damages other players near the holder. false: it only damages the holder (monsters are always damaged)."
                },
                "overcharge_hev_multiplier":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Damage multiplier of the overcharge explosion when the holder is HEV (to himself and everything around). 1.0 is the same damage as the other roles."
                },
                "recoil_max_speed":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Maximum horizontal speed the recoil can give a full charge. The recoil only happens on the ground, is never vertical and never pushes the player past this speed. 0 disables the recoil."
                }
            }
        }""";
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.charge_time = float( config[ "charge_time" ] );
        this.charge_steps = int( config[ "charge_steps" ] );
        this.min_charge_time = config.ValueOrDefault( "min_charge_time", this.min_charge_time, false, false );
        this.charge_step_ammo = int( config[ "charge_step_ammo" ] );
        this.overcharge_time_min = float( config[ "overcharge_time_min" ] );
        this.overcharge_time_max = Math.max( this.overcharge_time_min, float( config[ "overcharge_time_max" ] ) );
        this.explosion_damage = int( config[ "explosion_damage" ] );
        this.overcharge_radius = config.ValueOrDefault( "overcharge_radius", this.overcharge_radius, false, false );
        this.overcharge_friendly_fire = config.ValueOrDefault( "overcharge_friendly_fire", this.overcharge_friendly_fire, false, false );
        this.overcharge_hev_multiplier = config.ValueOrDefault( "overcharge_hev_multiplier", this.overcharge_hev_multiplier, false, false );
        this.recoil_max_speed = config.ValueOrDefault( "recoil_max_speed", this.recoil_max_speed, false, false );
        return ASWeaponConfig::Register( config );
    }

    void Precache() override
    {
        g_SoundSystem.PrecacheSound( "weapons/gauss2.wav" );
        g_SoundSystem.PrecacheSound( "weapons/electro4.wav" );
        g_SoundSystem.PrecacheSound( "weapons/electro5.wav" );
        g_SoundSystem.PrecacheSound( "weapons/electro6.wav" );
        g_SoundSystem.PrecacheSound( "ambience/pulsemachine.wav" );
        g_SoundSystem.PrecacheSound( "weapons/explode3.wav" );
        g_SoundSystem.PrecacheSound( "weapons/explode4.wav" );
        g_SoundSystem.PrecacheSound( "weapons/explode5.wav" );
        this.explosion_sprite = g_Game.PrecacheModel( "sprites/zerogxplode.spr" );
        this.shockwave_sprite = g_Game.PrecacheModel( "sprites/shockwave.spr" );
        this.metal_gibs = g_Game.PrecacheModel( "models/metalplategibs.mdl" );
        this.lightning = g_Game.PrecacheModel( "sprites/lgtning.spr" );
        ASWeaponConfig::Precache();
    }
}

ASWeaponProtoGaussConfig gpWeaponProtoGaussConfig;

// Same order as the Half-Life gauss view model
enum WeaponProtoGaussAnim
{
    Idle = 0,
    Idle2,
    Fidget,
    SpinUp,
    Spin,
    Fire,
    Fire2,
    Holster,
    Draw
};

enum ProtoGaussState
{
    Off = 0,    // not charging
    SpinUp,     // spin-up animation playing
    Charging    // charging / fully charged / overcharging
};

class weapon_bts_protogauss : BTS_FireWeapon // disable-line W120
{
    ASWeaponConfig@ get_config() override
    {
        return @gpWeaponProtoGaussConfig;
    }

    private int m_iState = ProtoGaussState::Off;
    private float m_flChargeStart = 0.0f;
    private int m_iStepsTaken = 0;
    // Seconds fully charged before this particular charge explodes (random every charge)
    private float m_flOverchargeLimit = 0.0f;
    // The explosion time is rolled once, when the electrical noise starts
    private bool m_bOverchargeRolled = false;
    private float m_flNextWarning = 0.0f;
    private float m_flPlayAftershock = 0.0f;

    bool Deploy() override
    {
        this.m_iState = ProtoGaussState::Off;
        this.m_flPlayAftershock = 0.0f;
        return BTS_FireWeapon::Deploy();
    }

    void StopChargeSound()
    {
        CBasePlayer@ player = this.owner;

        if( player !is null )
            g_SoundSystem.StopSound( player.edict(), CHAN_WEAPON, "ambience/pulsemachine.wav" );
    }

    // Drop the charge without firing
    void ResetCharge()
    {
        this.m_iState = ProtoGaussState::Off;
        this.m_iStepsTaken = 0;
        this.m_bOverchargeRolled = false;
        this.StopChargeSound();
    }

    void Holster( int skiplocal = 0 ) override
    {
        this.ResetCharge();
        BTS_FireWeapon::Holster( skiplocal );
    }

    void UpdateOnRemove() override
    {
        this.ResetCharge();
        BTS_FireWeapon::UpdateOnRemove();
    }

    // Seconds after pressing at which chunk number n (0 based) is taken: chunk 0 on press, the last one at full charge
    float StepTime( int n )
    {
        int steps = gpWeaponProtoGaussConfig.charge_steps;

        if( steps <= 1 )
            return 0.0f;

        return gpWeaponProtoGaussConfig.charge_time * float( n ) / float( steps - 1 );
    }

    // Takes one chunk of ammo. Returns false if it ran dry while there were still chunks pending.
    bool TakeChargeAmmo( CBasePlayer@ player )
    {
        int ammo = player.m_rgAmmo( self.m_iPrimaryAmmoType );
        int take = Math.min( ammo, gpWeaponProtoGaussConfig.charge_step_ammo );

        player.m_rgAmmo( self.m_iPrimaryAmmoType, ammo - take );
        this.m_iStepsTaken++;

        return !( ammo - take <= 0 && this.m_iStepsTaken < gpWeaponProtoGaussConfig.charge_steps );
    }

    // 0.0 -> 1.0 along the charge time
    float ChargeFraction()
    {
        return Math.clamp( 0.0f, 1.0f, ( g_Engine.time - this.m_flChargeStart ) / gpWeaponProtoGaussConfig.charge_time );
    }

    void PrimaryAttack()
    {
        CBasePlayer@ player = this.owner;

        // Can't charge underwater. Discharge if it was charging.
        if( player.pev.waterlevel == 3 )
        {
            if( this.m_iState != ProtoGaussState::Off )
            {
                this.ResetCharge();
                g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "weapons/electro4.wav", 1.0f, ATTN_NORM, 0, 80 + Math.RandomLong( 0, 0x3F ) );
                PlayAnim( WeaponProtoGaussAnim::Idle );
            }
            else
            {
                this.PlayEmptySound();
            }

            self.m_flNextPrimaryAttack = g_Engine.time + 0.5f;
            return;
        }

        switch( this.m_iState )
        {
            case ProtoGaussState::Off:
            {
                if( player.m_rgAmmo( self.m_iPrimaryAmmoType ) <= 0 )
                {
                    this.PlayEmptySound();
                    self.m_flNextPrimaryAttack = g_Engine.time + 0.5f;
                    return;
                }

                this.m_iState = ProtoGaussState::SpinUp;
                this.m_iStepsTaken = 0;
                this.m_flChargeStart = g_Engine.time;
                this.m_flNextWarning = 0.0f;
                this.m_bOverchargeRolled = false;

                if( PROTOGAUSS_DEBUG )
                    g_EngineFuncs.ServerPrint( "[protogauss] overcharge limit this charge: " + this.m_flOverchargeLimit + "s after full charge\n" );

                // The first chunk of ammo is taken as soon as the button is pressed, even for a quick tap
                this.TakeChargeAmmo( player );

                player.m_iWeaponVolume = 256;

                PlayAnim( WeaponProtoGaussAnim::SpinUp );
                self.m_flTimeWeaponIdle = g_Engine.time + 0.5f;

                g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "ambience/pulsemachine.wav", 1.0f, ATTN_NORM, 0, 110 );
                break;
            }
            case ProtoGaussState::SpinUp:
            {
                if( self.m_flTimeWeaponIdle < g_Engine.time )
                {
                    PlayAnim( WeaponProtoGaussAnim::Spin );
                    this.m_iState = ProtoGaussState::Charging;
                }
                break;
            }
            case ProtoGaussState::Charging:
            {
                this.Charging( player );
                break;
            }
        }
    }

    void Charging( CBasePlayer@ player )
    {
        float held = g_Engine.time - this.m_flChargeStart;
        float chargeTime = gpWeaponProtoGaussConfig.charge_time;
        int steps = gpWeaponProtoGaussConfig.charge_steps;

        player.m_iWeaponVolume = 256;

        // The remaining chunks are spread along the charge, the last one when fully charged. Stops once fully charged.
        if( this.m_iStepsTaken < steps && held >= this.StepTime( this.m_iStepsTaken ) )
        {
            if( !this.TakeChargeAmmo( player ) )
            {
                // Out of ammo! force the gun to fire with whatever it has
                this.FireCharge();
                self.m_flNextPrimaryAttack = g_Engine.time + 1.0f;
                return;
            }
        }

        // Charge sound climbs with the charge, past full charge it goes to the max (overcharge warning)
        int pitch = int( 100.0f + this.ChargeFraction() * 150.0f );
        g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "ambience/pulsemachine.wav", 1.0f, ATTN_NORM, SND_CHANGE_PITCH, Math.min( 255, pitch ) );

        // Overcharging: shake and zap more and more until it blows
        float overTime = held - chargeTime;

        if( overTime > 0.0f )
        {
            // The electrical noise just started: roll how long until it blows. The spark colour and speed follow this time.
            if( !this.m_bOverchargeRolled )
            {
                this.m_bOverchargeRolled = true;
                this.m_flOverchargeLimit = Math.RandomFloat( gpWeaponProtoGaussConfig.overcharge_time_min, gpWeaponProtoGaussConfig.overcharge_time_max );
                this.m_flNextWarning = 0.0f;
            }

            if( overTime >= this.m_flOverchargeLimit )
            {
                this.Overcharge();
                return;
            }

            if( g_Engine.time >= this.m_flNextWarning )
            {
                float intensity = Math.clamp( 0.0f, 1.0f, overTime / Math.max( 0.1f, this.m_flOverchargeLimit ) );

                g_PlayerFuncs.ScreenShake( player.pev.origin, 1.0f + intensity * 5.0f, 100.0f, 0.4f, 64.0f );
                this.ElectricArcs( player, 1 + int( intensity * 3.0f ), intensity );
                g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, "weapons/electro" + Math.RandomLong( 4, 6 ) + ".wav", 0.5f + intensity * 0.5f, ATTN_NORM, 0, 90 + Math.RandomLong( 0, 0x3F ) );

                this.m_flNextWarning = g_Engine.time + ( 0.6f - intensity * 0.45f ); // zaps get faster the closer it is to blowing
            }
        }
    }

    // Electric arcs jumping from the weapon (TE_BEAMPOINTS), more of them the closer it is to blowing up.
    // intensity 0.0 -> 1.0: orange when the overcharge starts, white when it is about to blow
    void ElectricArcs( CBasePlayer@ player, int count, float intensity )
    {
        intensity = Math.clamp( 0.0f, 1.0f, intensity );

        int arc_r = 255;
        int arc_g = 128 + int( intensity * 127.0f );
        int arc_b = int( intensity * 255.0f );

        Math.MakeVectors( player.pev.v_angle );
        Vector vecStart = player.GetGunPosition() + g_Engine.v_forward * 16.0f + g_Engine.v_right * 8.0f - g_Engine.v_up * 8.0f;

        int sprite = ( gpWeaponProtoGaussConfig.lightning != 0 ? gpWeaponProtoGaussConfig.lightning : int( models::laserbeam ) );

        for( int i = 0; i < count; i++ )
        {
            Vector vecEnd = vecStart + Vector( Math.RandomFloat( -72.0f, 72.0f ), Math.RandomFloat( -72.0f, 72.0f ), Math.RandomFloat( -48.0f, 48.0f ) );

            // Stop at walls
            TraceResult tr;
            g_Utility.TraceLine( vecStart, vecEnd, ignore_monsters, player.edict(), tr );

            NetworkMessage msg( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, vecStart );
                msg.WriteByte( TE_BEAMPOINTS );
                msg.WriteCoord( vecStart.x );
                msg.WriteCoord( vecStart.y );
                msg.WriteCoord( vecStart.z );
                msg.WriteCoord( tr.vecEndPos.x );
                msg.WriteCoord( tr.vecEndPos.y );
                msg.WriteCoord( tr.vecEndPos.z );
                msg.WriteShort( sprite );
                msg.WriteByte( 0 );   // framestart
                msg.WriteByte( 10 );  // framerate
                msg.WriteByte( 2 );   // life (0.2s)
                msg.WriteByte( 8 );   // width
                msg.WriteByte( 40 );  // noise (jagged)
                msg.WriteByte( arc_r ); // r
                msg.WriteByte( arc_g ); // g
                msg.WriteByte( arc_b ); // b
                msg.WriteByte( 255 ); // brightness
                msg.WriteByte( 10 );  // scroll rate
            msg.End();
        }
    }

    // Held too long: the weapon blows up. It is destroyed, hurts what is around and kills the holder (HEV holders take less)
    void Overcharge()
    {
        CBasePlayer@ player = this.owner;

        if( player is null )
            return;

        ASWeaponProtoGaussConfig@ cfg = @gpWeaponProtoGaussConfig;

        bool hev = util::IsHEV( player );
        float damage = float( cfg.explosion_damage ) * ( hev ? cfg.overcharge_hev_multiplier : 1.0f );
        Vector origin = player.pev.origin + Vector( 0, 0, 16 );

        this.ResetCharge();

        g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, "weapons/electro6.wav", 1.0f, ATTN_NORM, 0, 75 );
        g_PlayerFuncs.ScreenFade( player, Vector( 255, 128, 0 ), 1.0f, 0.2f, 200, FFADE_IN );

        this.ExplosionEffects( origin, cfg.overcharge_radius );

        // Everything around first, the holder is dealt with after
        this.ExplosionDamage( player, origin, damage, cfg.overcharge_radius );

        // The weapon is gone. Removed before the holder dies so it can't be dropped and picked up again
        entvars_t@ pevPlayer = player.pev;
        bool alive = player.IsAlive();
        self.DestroyItem();

        // Nothing of this weapon is used from here on
        if( !alive )
            return;

        if( hev )
        {
            // bts_rc makes HEV immune to DMG_RADIATION by zeroing the WHOLE damage if that bit is set (PlayerClass.as),
            // so the HEV only gets blast and shock. He is only hurt, never killed: the damage can't take his health below 1.
            float safe_damage = Math.min( damage, pevPlayer.health - 1.0f );

            if( safe_damage > 0.0f )
                player.TakeDamage( pevPlayer, pevPlayer, safe_damage, ( DMG_BLAST | DMG_SHOCK ) );
        }
        else
        {
            player.TakeDamage( pevPlayer, pevPlayer, Math.max( damage, 1000.0f ), ( DMG_BLAST | DMG_SHOCK | DMG_RADIATION | DMG_ALWAYSGIB ) );

            // Armor can absorb part of it, he always dies anyway
            if( player.IsAlive() )
                player.Killed( pevPlayer, GIB_ALWAYS );
        }
    }

    // Blast, orange shockwaves and metallic gibs (the weapon breaking apart)
    void ExplosionEffects( const Vector&in origin, float radius )
    {
        ASWeaponProtoGaussConfig@ cfg = @gpWeaponProtoGaussConfig;

        NetworkMessage blast( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, origin );
            blast.WriteByte( TE_EXPLOSION );
            blast.WriteCoord( origin.x );
            blast.WriteCoord( origin.y );
            blast.WriteCoord( origin.z );
            blast.WriteShort( cfg.explosion_sprite );
            blast.WriteByte( 30 ); // scale * 10
            blast.WriteByte( 15 ); // framerate
            blast.WriteByte( 0 );  // flags
        blast.End();

        g_SoundSystem.EmitSound( g_EntityFuncs.Instance( 0 ).edict(), CHAN_STATIC, "weapons/explode" + Math.RandomLong( 3, 5 ) + ".wav", 1.0f, ATTN_NONE );

        // Two orange rings growing up to the damage radius
        for( int ring = 0; ring < 2; ring++ )
        {
            float reach = radius * ( ring == 0 ? 1.0f : 0.65f );

            NetworkMessage wave( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, origin );
                wave.WriteByte( TE_BEAMCYLINDER );
                wave.WriteCoord( origin.x );
                wave.WriteCoord( origin.y );
                wave.WriteCoord( origin.z );
                wave.WriteCoord( origin.x );
                wave.WriteCoord( origin.y );
                wave.WriteCoord( origin.z + reach );
                wave.WriteShort( cfg.shockwave_sprite );
                wave.WriteByte( 0 );   // framestart
                wave.WriteByte( 0 );   // framerate
                wave.WriteByte( ring == 0 ? 6 : 4 ); // life (0.1s units)
                wave.WriteByte( ring == 0 ? 40 : 24 ); // width
                wave.WriteByte( 0 );   // noise
                wave.WriteByte( 255 ); // r
                wave.WriteByte( 128 ); // g
                wave.WriteByte( 0 );   // b
                wave.WriteByte( 220 ); // brightness
                wave.WriteByte( 0 );   // speed
            wave.End();
        }

        NetworkMessage gibs( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, origin );
            gibs.WriteByte( TE_BREAKMODEL );
            gibs.WriteCoord( origin.x );
            gibs.WriteCoord( origin.y );
            gibs.WriteCoord( origin.z );
            gibs.WriteCoord( 16 ); // size
            gibs.WriteCoord( 16 );
            gibs.WriteCoord( 16 );
            gibs.WriteCoord( 0 );  // velocity
            gibs.WriteCoord( 0 );
            gibs.WriteCoord( 120 );
            gibs.WriteByte( 40 );  // random velocity
            gibs.WriteShort( cfg.metal_gibs );
            gibs.WriteByte( 24 );  // count
            gibs.WriteByte( 30 );  // life (0.1s units)
            gibs.WriteByte( 2 );   // BREAK_METAL
        gibs.End();

        g_Utility.Sparks( origin );
    }

    // Radius damage with falloff. Monsters (enemies and allies) are always hurt, other players only if overcharge_friendly_fire is on.
    void ExplosionDamage( CBasePlayer@ holder, const Vector&in origin, float damage, float radius )
    {
        bool friendly_fire = gpWeaponProtoGaussConfig.overcharge_friendly_fire;

        // HEV holder: he survives it, everything it kills around him is gibbed
        bool hev = util::IsHEV( holder );

        CBaseEntity@ entity = null;

        while( ( @entity = g_EntityFuncs.FindEntityInSphere( entity, origin, radius, "*", "classname" ) ) !is null )
        {
            // The holder is handled by the caller
            if( entity.edict() is holder.edict() || entity.pev.takedamage == DAMAGE_NO )
                continue;

            bool is_player = entity.IsPlayer();

            if( is_player && !friendly_fire )
                continue;

            // Walls stop the blast
            Vector target = entity.Center();
            TraceResult tr;
            g_Utility.TraceLine( origin, target, ignore_monsters, holder.edict(), tr );

            if( tr.flFraction < 1.0f && g_EntityFuncs.Instance( tr.pHit ) !is entity )
                continue;

            float scaled = damage * ( 1.0f - Math.min( 1.0f, ( target - origin ).Length() / radius ) );

            if( scaled <= 0.0f )
                continue;

            // The weapon is the attacker against players so the server's own friendly fire setting doesn't cancel it, this option controls it
            entvars_t@ attacker = ( is_player ? self.pev : holder.pev );
            entity.TakeDamage( self.pev, attacker, scaled, ( hev ? ( DMG_BLAST | DMG_ALWAYSGIB ) : DMG_BLAST ) );
        }
    }

    void WeaponIdle() override
    {
        self.ResetEmptySound();

        CBasePlayer@ player = this.owner;

        // Button released while charging
        if( this.m_iState != ProtoGaussState::Off )
        {
            // Released too early: keep charging by itself until the minimum charge time, then fire
            float minCharge = Math.min( gpWeaponProtoGaussConfig.min_charge_time, gpWeaponProtoGaussConfig.charge_time );

            if( g_Engine.time - this.m_flChargeStart < minCharge )
            {
                this.PrimaryAttack();
                return;
            }

            this.FireCharge();
            return;
        }

        // Aftershock static discharge
        if( this.m_flPlayAftershock > 0.0f && this.m_flPlayAftershock < g_Engine.time )
        {
            switch( Math.RandomLong( 0, 3 ) )
            {
                case 0: g_SoundSystem.EmitSound( player.edict(), CHAN_WEAPON, "weapons/electro4.wav", Math.RandomFloat( 0.7f, 0.8f ), ATTN_NORM ); break;
                case 1: g_SoundSystem.EmitSound( player.edict(), CHAN_WEAPON, "weapons/electro5.wav", Math.RandomFloat( 0.7f, 0.8f ), ATTN_NORM ); break;
                case 2: g_SoundSystem.EmitSound( player.edict(), CHAN_WEAPON, "weapons/electro6.wav", Math.RandomFloat( 0.7f, 0.8f ), ATTN_NORM ); break;
            }

            this.m_flPlayAftershock = 0.0f;
        }

        BTS_FireWeapon::WeaponIdle();
    }

    float Idle() override
    {
        float flRand = Math.RandomFloat( 0.0f, 1.0f );

        if( flRand <= 0.5f )
        {
            PlayAnim( WeaponProtoGaussAnim::Idle );
            return Math.RandomFloat( 10.0f, 15.0f );
        }
        else if( flRand <= 0.75f )
        {
            PlayAnim( WeaponProtoGaussAnim::Idle2 );
            return Math.RandomFloat( 10.0f, 15.0f );
        }

        PlayAnim( WeaponProtoGaussAnim::Fidget );
        return 3.0f;
    }

    // Recoil, the more charged the harder. Built so it can't be used to skip parts of a map / speedrun:
    //  - only when standing on the ground (no air-chaining, ladders or water)
    //  - always horizontal: aiming up or down never launches the player up (no rocket jumping)
    //  - never pushes past recoil_max_speed (and never slows down whoever is already faster), so shots can't be stacked into speed
    void ApplyRecoil( CBasePlayer@ player, const Vector&in aiming, float fraction )
    {
        float maxSpeed = gpWeaponProtoGaussConfig.recoil_max_speed;

        if( maxSpeed <= 0.0f || ( player.pev.flags & FL_ONGROUND ) == 0 )
            return;

        // Opposite of where the player aims, flattened to the ground plane
        Vector back = Vector( -aiming.x, -aiming.y, 0.0f );
        float length = back.Length();

        // Aiming straight up/down: nothing to push
        if( length < 0.1f )
            return;

        back = back * ( 1.0f / length );

        Vector velocity = player.pev.velocity;
        Vector horizontal = Vector( velocity.x, velocity.y, 0.0f );
        float oldSpeed = horizontal.Length();

        Vector pushed = horizontal + back * ( maxSpeed * fraction );
        float newSpeed = pushed.Length();
        float limit = Math.max( maxSpeed, oldSpeed );

        if( newSpeed > limit )
            pushed = pushed * ( limit / newSpeed );

        // Lift off the ground a little so the ground friction doesn't eat the push, only as much as there is room for
        Vector origin = player.pev.origin;
        TraceResult tr;
        g_Utility.TraceHull( origin, origin + Vector( 0.0f, 0.0f, 10.0f ), ignore_monsters, ( ( player.pev.flags & FL_DUCKING ) != 0 ? head_hull : human_hull ), player.edict(), tr );

        if( tr.fStartSolid == 0 && tr.fAllSolid == 0 && tr.flFraction > 0.0f )
            g_EntityFuncs.SetOrigin( player, origin + Vector( 0.0f, 0.0f, 10.0f * tr.flFraction ) );

        // The vertical speed is left alone, the shot never adds any
        player.pev.velocity = Vector( pushed.x, pushed.y, velocity.z );
    }

    // Release the charge: damage scales with how many charge steps were reached
    void FireCharge()
    {
        CBasePlayer@ player = this.owner;

        // primary_damage is the damage of ONE charge step: step 1 (taken when the button is pressed) = 1x, step 2 = 2x ... up to charge_steps
        // and it stays there until it overcharges.
        int steps = Math.clamp( 1, gpWeaponProtoGaussConfig.charge_steps, this.m_iStepsTaken );
        float damage = this.config.primary_damage * float( steps );
        float fraction = float( steps ) / float( gpWeaponProtoGaussConfig.charge_steps );

        this.m_iState = ProtoGaussState::Off;
        this.m_iStepsTaken = 0;
        this.m_bOverchargeRolled = false;

        Math.MakeVectors( player.pev.v_angle + player.pev.punchangle );
        Vector vecAiming = g_Engine.v_forward;
        Vector vecSrc = player.GetGunPosition();
        Vector vecMuzzle = vecSrc + g_Engine.v_up * -8.0f + g_Engine.v_right * 8.0f;

        this.ApplyRecoil( player, vecAiming, fraction );

        player.SetAnimation( PLAYER_ATTACK1 );
        PlayAnim( ( Math.RandomLong( 0, 1 ) == 0 ) ? WeaponProtoGaussAnim::Fire : WeaponProtoGaussAnim::Fire2 );

        this.SetCooldown( util::IsTrainedPersonal( player ), AttackType::Primary );
        self.m_flTimeWeaponIdle = g_Engine.time + 1.0f;

        // Time until aftershock 'static discharge' sound
        this.m_flPlayAftershock = g_Engine.time + Math.RandomFloat( 0.3f, 0.8f );

        this.Fire( player, vecSrc, vecMuzzle, vecAiming, damage, fraction );
    }

    // The robo grunts (robogrunt.as / robogrunt_boss.as) scale every damage by its type, and the heavy one's shield hitgroup takes none.
    bool IsArmoredRobot( CBaseEntity@ entity )
    {
        string model = string( entity.pev.model );

        return ( model == "models/bts_rc/monsters/rgrunt_opfor.mdl" || model == "models/bts_rc/monsters/robothwgrunt.mdl" );
    }

    // The beam is armor piercing: after the regular hit (so the robot still reacts, smokes, shows sparks...) whatever its armor
    // took away from the damage is applied directly, so it always loses the full damage of the shot.
    void PierceArmor( CBasePlayer@ player, CBaseEntity@ entity, float damage, float healthBefore, const Vector&in hitPos )
    {
        // The regular hit already killed it
        if( !entity.IsAlive() )
            return;

        float missing = damage - ( healthBefore - entity.pev.health );

        if( missing <= 0.0f )
            return;

        g_Utility.Sparks( hitPos );

        entity.pev.health -= missing;

        if( entity.pev.health <= 0.0f )
        {
            entity.pev.health = 0.0f;
            entity.Killed( player.pev, GIB_NORMAL );
        }
    }

    // One TE_BEAMPOINTS segment of the shot. Orange when weak -> white when fully charged.
    void DrawBeam( const Vector&in start, const Vector&in end, float fraction )
    {
        fraction = Math.clamp( 0.0f, 1.0f, fraction );

        NetworkMessage msg( MSG_BROADCAST, NetworkMessages::SVC_TEMPENTITY );
            msg.WriteByte( TE_BEAMPOINTS );
            msg.WriteCoord( start.x );
            msg.WriteCoord( start.y );
            msg.WriteCoord( start.z );
            msg.WriteCoord( end.x );
            msg.WriteCoord( end.y );
            msg.WriteCoord( end.z );
            msg.WriteShort( models::laserbeam );
            msg.WriteByte( 0 );  // framestart
            msg.WriteByte( 1 );  // framerate
            msg.WriteByte( 1 );  // life
            msg.WriteByte( 10 + int( fraction * 20.0f ) ); // width
            msg.WriteByte( 3 + int( ( 1.0f - fraction ) * 6.0f ) ); // noise
            msg.WriteByte( 250 );
            msg.WriteByte( 200 + int( fraction * 50.0f ) );
            msg.WriteByte( 10 + int( fraction * 240.0f ) );
            msg.WriteByte( 250 ); // brightness
            msg.WriteByte( 1 );  // scroll rate
        msg.End();
    }

    void Fire( CBasePlayer@ player, Vector&in vecOrigSrc, Vector&in vecMuzzle, Vector&in vecDirIn, float flDamage, float fraction )
    {
        player.m_iWeaponVolume = 450;
        player.pev.punchangle.x = -3.0f;

        float startDamage = flDamage;
        Vector vecSrc = vecOrigSrc;
        Vector vecDir = vecDirIn;
        Vector vecDest = vecSrc + vecDir * 8192.0f;
        edict_t@ pentIgnore = player.edict();
        TraceResult tr, effect_tr;
        int nMaxHits = 10;

        g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, "weapons/gauss2.wav", 1.0f, ATTN_NORM, 0, 95 + Math.RandomLong( 0, 0xF ) );
        this.StopChargeSound();
        this.StartSchedule( g_Scheduler.SetTimeout( @this, "StopChargeSound", 0.1f ) ); // in case the first stop doesn't take effect

        // Visible beam from the muzzle. Orange when weak -> white when fully charged.
        g_Utility.TraceLine( vecSrc, vecDest, dont_ignore_monsters, pentIgnore, effect_tr );

        this.DrawBeam( vecMuzzle, effect_tr.vecEndPos, fraction );

        bool firstBeam = true;

        while( flDamage > 10.0f && nMaxHits > 0 )
        {
            nMaxHits--;

            g_Utility.TraceLine( vecSrc, vecDest, dont_ignore_monsters, pentIgnore, tr );

            if( tr.fAllSolid > 0 )
                break;

            CBaseEntity@ pEntity = g_EntityFuncs.Instance( tr.pHit );

            if( pEntity is null )
                break;

            if( firstBeam )
            {
                player.pev.effects |= EF_MUZZLEFLASH;
                firstBeam = false;
            }

            if( pEntity.pev.takedamage > 0 )
            {
                float healthBefore = pEntity.pev.health;

                g_WeaponFuncs.ClearMultiDamage();
                pEntity.TraceAttack( player.pev, flDamage, vecDir, tr, DMG_ENERGYBEAM );
                g_WeaponFuncs.ApplyMultiDamage( player.pev, player.pev );

                if( this.IsArmoredRobot( pEntity ) )
                    this.PierceArmor( player, pEntity, flDamage, healthBefore, tr.vecEndPos );
            }

            if( pEntity.ReflectGauss() )
            {
                @pentIgnore = null;

                float n = -( DotProduct( tr.vecPlaneNormal, vecDir ) );

                if( n < 0.5f ) // 60 degrees
                {
                    // reflect
                    Vector r = 2.0f * tr.vecPlaneNormal * n + vecDir;
                    vecDir = r;
                    vecSrc = tr.vecEndPos + vecDir * 8.0f;
                    vecDest = vecSrc + vecDir * 8192.0f;

                    // Draw the reflected segment too
                    TraceResult bounce_tr;
                    g_Utility.TraceLine( vecSrc, vecDest, dont_ignore_monsters, null, bounce_tr );
                    this.DrawBeam( tr.vecEndPos, bounce_tr.vecEndPos, fraction * ( flDamage / startDamage ) );

                    // explode a bit
                    g_WeaponFuncs.RadiusDamage( tr.vecEndPos, self.pev, player.pev, flDamage * n, Math.min( flDamage * 1.75f, 350.0f ), CLASS_NONE, DMG_BLAST );

                    // lose energy
                    if( n == 0.0f )
                        n = 0.1f;

                    flDamage = flDamage * ( 1.0f - n );
                }
                else
                {
                    // Hit a wall head-on: scorch it and stop. No punching through walls.
                    g_Utility.DecalTrace( tr, Math.RandomLong( decal_e::DECAL_SMALLSCORCH1, decal_e::DECAL_SMALLSCORCH3 ) );
                    g_Utility.Sparks( tr.vecEndPos );
                    flDamage = 0.0f;
                }
            }
            else
            {
                vecSrc = tr.vecEndPos + vecDir;
                @pentIgnore = pEntity.edict();
            }
        }
    }
}
