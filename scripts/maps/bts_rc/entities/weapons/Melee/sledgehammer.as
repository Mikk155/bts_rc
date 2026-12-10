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
 *   Author: AraseFiq
 */

/*
 *   Slow and heavy melee weapon powered by an energy pool.
 *   Primary:   slow swing, costs no energy.
 *   Secondary: hold to charge, energy burns while charging (like the Gauss gun).
 *              Burning at least "charge_min_energy" gives the heavy hit, less is a weak swing.
 *              A full charge can be held until the player releases to strike.
 *              Running out of stamina while charging forces the strike.
 *   Energy comes back slowly after a delay (like the Hornet gun).
 */

enum WeaponSledgeHammerAnim
{
    Idle1 = 0,
    Idle2,
    Idle3,
    Draw,
    Holster,
    Attack1Hit,
    Attack1Miss,
    Attack2Hit,
    Attack2Miss,
    Attack3Hit,
    Attack3Miss,
    AttackBigWind,
    AttackBigHit,
    AttackBigMiss,
    AttackBigLoop
};

const string SLEDGE_CHARGE_SOUND = "player/breathe1.wav";

final class ASWeaponSledgeHammerConfig : ASWeaponConfig
{
    // Seconds of charging needed to burn "charge_max_energy"
    float charge_time = 2.5f;
    // Energy that must be burnt to get the heavy hit. also required to start charging
    int charge_min_energy = 20;
    // Charging stops burning energy here
    int charge_max_energy = 30;
    // Damage when released before "charge_min_energy" was burnt
    float charge_weak_damage = 30.0f;
    // Damage at "charge_max_energy". "secondary_damage" is the damage at "charge_min_energy"
    float charge_full_damage = 150.0f;
    // Seconds the wind up animation plays before the charge loop starts. match it to the model: frames / fps
    float charge_windup_time = 2.0f;
    // Restart the charge loop animation every this many seconds. zero sends it once, for models whose sequence loops by itself
    float charge_loop_time = 0.0f;
    // Seconds after the recovery of a charged attack before energy starts coming back
    float energy_regen_delay = 3.0f;
    // Seconds per unit of energy regenerated. This is the base speed, the multipliers below change it depending on what the player is doing
    float energy_regen_interval = 0.6f;
    // Regeneration speed multipliers. 2.0 = twice as fast, 0.5 = half as fast
    // Standing still
    float energy_regen_still_multiplier = 1.0f;
    // Walking (slow / crouched movement)
    float energy_regen_walk_multiplier = 0.5f;
    // Running
    float energy_regen_run_multiplier = 0.25f;
    // In the air: jumping, falling, ladders
    float energy_regen_jump_multiplier = 0.12f;

    const string& GetName() const override {
        return "weapon_bts_sledgehammer";
    }

    const string& get_view_model() override {
        return "models/bts_rc/weapons/v_sledgehammer.mdl";
    }

    const string& get_world_model() override {
        return "models/bts_rc/weapons/w_sledgehammer.mdl";
    }

    const string& get_player_model() override {
        return "models/bts_rc/weapons/p_sledgehammer.mdl";
    }

    const string& get_animation_extension() override {
        return "crowbar";
    }

    const uint8 get_animation_draw() override {
        return WeaponSledgeHammerAnim::Draw;
    }

    const string& get_primary_ammo() override {
        return "stamina";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Weapon configuration",
            "description": "Sledgehammer charge and energy configuration",
            "allOf":
            [
                "ASWeaponConfig"
            ],
            "properties":
            {
                "charge_time": { "type": "number", "minimum": 0.1, "description": "Seconds to burn the maximum energy" },
                "charge_min_energy": { "type": "integer", "minimum": 1, "description": "Energy burnt needed for a heavy hit" },
                "charge_max_energy": { "type": "integer", "minimum": 1, "description": "Maximum energy burnt per charge" },
                "charge_weak_damage": { "type": "number", "description": "Damage of an under-charged swing" },
                "charge_full_damage": { "type": "number", "description": "Damage of a fully charged swing" },
                "charge_windup_time": { "type": "number", "minimum": 0, "description": "Seconds of wind up animation before the charge loop" },
                "charge_loop_time": { "type": "number", "minimum": 0, "description": "Seconds between restarts of the charge loop animation. 0 sends it once" },
                "energy_regen_delay": { "type": "number", "minimum": 0, "description": "Delay before energy regenerates" },
                "energy_regen_interval": { "type": "number", "minimum": 0.05, "description": "Seconds per energy unit. Base speed, running uses it as it is" },
                "energy_regen_still_multiplier": { "type": "number", "minimum": 0, "description": "Regeneration speed multiplier while standing still" },
                "energy_regen_walk_multiplier": { "type": "number", "minimum": 0, "description": "Regeneration speed multiplier while walking" },
                "energy_regen_run_multiplier": { "type": "number", "minimum": 0, "description": "Regeneration speed multiplier while running" },
                "energy_regen_jump_multiplier": { "type": "number", "minimum": 0, "description": "Regeneration speed multiplier while in the air (jumping / falling)" }
            }
        }""";
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.charge_time = config.ValueOrDefault( "charge_time", this.charge_time, false, false );
        this.charge_min_energy = config.ValueOrDefault( "charge_min_energy", this.charge_min_energy, false, false );
        this.charge_max_energy = config.ValueOrDefault( "charge_max_energy", this.charge_max_energy, false, false );
        this.charge_weak_damage = config.ValueOrDefault( "charge_weak_damage", this.charge_weak_damage, false, false );
        this.charge_full_damage = config.ValueOrDefault( "charge_full_damage", this.charge_full_damage, false, false );
        this.charge_windup_time = config.ValueOrDefault( "charge_windup_time", this.charge_windup_time, false, false );
        this.charge_loop_time = config.ValueOrDefault( "charge_loop_time", this.charge_loop_time, false, false );
        this.energy_regen_delay = config.ValueOrDefault( "energy_regen_delay", this.energy_regen_delay, false, false );
        this.energy_regen_interval = config.ValueOrDefault( "energy_regen_interval", this.energy_regen_interval, false, false );
        this.energy_regen_still_multiplier = config.ValueOrDefault( "energy_regen_still_multiplier", this.energy_regen_still_multiplier, false, false );
        this.energy_regen_walk_multiplier = config.ValueOrDefault( "energy_regen_walk_multiplier", this.energy_regen_walk_multiplier, false, false );
        this.energy_regen_run_multiplier = config.ValueOrDefault( "energy_regen_run_multiplier", this.energy_regen_run_multiplier, false, false );
        this.energy_regen_jump_multiplier = config.ValueOrDefault( "energy_regen_jump_multiplier", this.energy_regen_jump_multiplier, false, false );

        return ASWeaponConfig::Register( config );
    }

    void Precache() override
    {
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sledge_miss1.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sledge_miss2.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sledge_hitwall1.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sledge_hitwall2.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sledge_hit1.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sledge_hit2.wav" );
        g_SoundSystem.PrecacheSound( "weapons/pwrench_hitbod3.wav" );
        g_SoundSystem.PrecacheSound( "weapons/pwrench_big_hitbod2.wav" );
        g_SoundSystem.PrecacheSound( "player/breathe1.wav" );
    //g_SoundSystem.PrecacheSound( "player/breathe2.wav" );
        g_SoundSystem.PrecacheSound( SLEDGE_CHARGE_SOUND );

        ASWeaponConfig::Precache();
    }

    // Called every player think while this weapon is active, even while attacks are on cooldown
    void PlayerThink( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        ASWeaponConfig::PlayerThink( player, weapon, character );

        weapon_bts_sledgehammer@ hammer = cast<weapon_bts_sledgehammer@>( CastToScriptClass( weapon ) );

        if( hammer !is null )
            hammer.EnergyThink( player );
    }
}

ASWeaponSledgeHammerConfig gpWeaponSledgeHammerConfig;

final class weapon_bts_sledgehammer : BTS_MeleeCharge // disable-line W120
{
    private float m_flChargeStart = 0.0f;
    private float m_flNextRegen = 0.0f;
    // Last time the regeneration was accounted, and the fraction of energy not yet given
    private float m_flLastRegen = 0.0f;
    private float m_flRegenAccum = 0.0f;
    private int m_iBurnt = 0;
    private float m_flNextLoopAnim = 0.0f;
    private EHandle m_hSoundSource;

    ASWeaponConfig@ get_config() override
    {
        return @gpWeaponSledgeHammerConfig;
    }

    void Spawn() override
    {
        BTS_MeleeCharge::Spawn();

        // Comes fully charged
        self.m_iDefaultAmmo = gpWeaponSledgeHammerConfig.primary_maxammo;
    }

    bool Deploy() override
    {
        // Clear any charge left over from dying or dropping the weapon while holding it
        m_WhackState = WhackState::Idle;
        StopChargeSound();
        return BTS_MeleeCharge::Deploy();
    }

    void Holster( int skiplocal = 0 ) override
    {
        // Switching away mid-charge wastes the energy already burnt
        if( m_WhackState == WhackState::Holding )
            DelayRegen( g_Engine.time );

        StopChargeSound();
        BTS_MeleeCharge::Holster( skiplocal );
    }

    void UpdateOnRemove() override
    {
        StopChargeSound();
        BTS_MeleeCharge::UpdateOnRemove();
    }

    void SecondaryAttack() override
    {
        // Not enough energy to start a charge
        if( m_WhackState == WhackState::Idle && !g_WeaponsConfig.infinite_ammo
        && GetEnergy( this.owner ) < gpWeaponSledgeHammerConfig.charge_min_energy )
        {
            //this.PlaySound( "player/breathe2.wav", 2.5f );
            self.m_flNextSecondaryAttack = g_Engine.time + 0.8f;
            return;
        }

        BTS_MeleeCharge::SecondaryAttack();
    }

    // Keep idle animations from cutting into the wind up and the charge loop
    void WeaponIdle() override
    {
        if( m_WhackState == WhackState::Holding )
            return;

        BTS_MeleeCharge::WeaponIdle();
    }

    void EnergyThink( CBasePlayer@ player )
    {
        if( m_WhackState != WhackState::Holding )
        {
            RegenerateEnergy( player );
            return;
        }

        BurnEnergy( player );

        // Out of stamina: strike now, even if the button is still held
        if( !g_WeaponsConfig.infinite_ammo && GetEnergy( player ) <= 0 )
        {
            ForceRelease( player );
            return;
        }

        float elapsed = g_Engine.time - m_flChargeStart;

        // Don't start the loop if the button is already up, the release swing is about to play
        if( elapsed >= gpWeaponSledgeHammerConfig.charge_windup_time && g_Engine.time >= m_flNextLoopAnim && ( player.pev.button & IN_ATTACK2 ) != 0 )
        {
            float loop_time = gpWeaponSledgeHammerConfig.charge_loop_time;
            m_flNextLoopAnim = g_Engine.time + ( loop_time > 0.0f ? loop_time : 999999.0f );
            this.PlayAnim( WeaponSledgeHammerAnim::AttackBigLoop );
        }

        g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_ITEM, SLEDGE_CHARGE_SOUND, 0.8f, ATTN_NORM, 0, 0 );
    }

    // Same steps BTS_MeleeCharge::ItemPostFrame does when the button is released
    private void ForceRelease( CBasePlayer@ player )
    {
        player.m_flNextAttack = 0.5f;
        m_WhackState = WhackState::Released;
        this.Attack( player, AttackType::Secondary );
        ForcePlayerAnim( 27, 30 ); // ref_shoot_wrench, crouch_shoot_wrench
        m_WhackState = WhackState::Idle;
    }

    private int GetEnergy( CBasePlayer@ player )
    {
        return player.m_rgAmmo( self.m_iPrimaryAmmoType );
    }

    // Burn energy according to how long we've been charging
    private void BurnEnergy( CBasePlayer@ player )
    {
        float fraction = Math.min( 1.0f, ( g_Engine.time - m_flChargeStart ) / gpWeaponSledgeHammerConfig.charge_time );
        int amount = int( fraction * gpWeaponSledgeHammerConfig.charge_max_energy ) - m_iBurnt;

        if( amount <= 0 )
            return;

        if( !g_WeaponsConfig.infinite_ammo )
        {
            int energy = GetEnergy( player );

            if( amount > energy )
                amount = energy;

            player.m_rgAmmo( self.m_iPrimaryAmmoType, energy - amount );
        }

        m_iBurnt += amount;
    }

    private void DelayRegen( float from )
    {
        m_flNextRegen = from + gpWeaponSledgeHammerConfig.energy_regen_delay;
    }

    // How fast the energy comes back right now, as a multiplier over "energy_regen_interval"
    private float GetRegenMultiplier( CBasePlayer@ player )
    {
        ASWeaponSledgeHammerConfig@ cfg = @gpWeaponSledgeHammerConfig;

        // In the air: jumping, falling, ladders...
        if( ( player.pev.flags & FL_ONGROUND ) == 0 )
            return cfg.energy_regen_jump_multiplier;

        Vector velocity = player.pev.velocity;
        float speed = Vector( velocity.x, velocity.y, 0.0f ).Length();

        if( speed < 10.0f )
            return cfg.energy_regen_still_multiplier;

        float maxSpeed = ( player.pev.maxspeed > 0.0f ? player.pev.maxspeed : g_EngineFuncs.CVarGetFloat( "sv_maxspeed" ) );

        if( maxSpeed <= 0.0f )
            maxSpeed = 270.0f;

        // Walking and crouch walking are well below running speed
        if( speed < maxSpeed * 0.6f )
            return cfg.energy_regen_walk_multiplier;

        return cfg.energy_regen_run_multiplier;
    }

    // Time based. The speed depends on what the player is doing (still > walking > running > jumping),
    // time that wasn't accounted live (holstered) is given at the base speed.
    private void RegenerateEnergy( CBasePlayer@ player )
    {
        float now = g_Engine.time;
        float from = Math.max( m_flLastRegen, m_flNextRegen );

        m_flLastRegen = now;

        if( now <= from )
            return;

        int energy = GetEnergy( player );
        int maximum = gpWeaponSledgeHammerConfig.primary_maxammo;

        if( energy >= maximum )
        {
            m_flRegenAccum = 0.0f;
            return;
        }

        float dt = now - from;
        float rate = 1.0f / gpWeaponSledgeHammerConfig.energy_regen_interval; // energy per second

        // Normal thinks are tiny steps. A big one is the time spent with the weapon holstered
        if( dt <= 0.5f )
            rate *= GetRegenMultiplier( player );

        m_flRegenAccum += dt * rate;

        int whole = int( m_flRegenAccum );

        if( whole > 0 )
        {
            player.m_rgAmmo( self.m_iPrimaryAmmoType, ( energy + whole > maximum ? maximum : energy + whole ) );
            m_flRegenAccum -= float( whole );
        }
    }

    private float GetChargeDamage()
    {
        ASWeaponSledgeHammerConfig@ cfg = @gpWeaponSledgeHammerConfig;

        if( m_iBurnt < cfg.charge_min_energy )
            return cfg.charge_weak_damage;

        int range = cfg.charge_max_energy - cfg.charge_min_energy;

        if( range <= 0 )
            return cfg.charge_full_damage;

        float fraction = Math.min( 1.0f, float( m_iBurnt - cfg.charge_min_energy ) / float( range ) );

        return cfg.secondary_damage + ( cfg.charge_full_damage - cfg.secondary_damage ) * fraction;
    }

    private void StartCharge( CBasePlayer@ player )
    {
        m_flChargeStart = g_Engine.time;
        m_iBurnt = 0;
        m_flNextLoopAnim = 0.0f;
        m_hSoundSource = player;

        g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_STATIC, SLEDGE_CHARGE_SOUND, 0.8f, ATTN_NORM, 0, 100 );
    }

    private void StopChargeSound()
    {
        CBaseEntity@ source = m_hSoundSource.GetEntity();

        if( source !is null )
            g_SoundSystem.StopSound( source.edict(), CHAN_STATIC, SLEDGE_CHARGE_SOUND );

        m_hSoundSource = EHandle();
    }

    void Attack( CBasePlayer@ player, AttackType type ) override
    {
        bool miss;
        TraceResult tr;
        CBaseEntity@ hit;

        bool is_trained_personal = util::IsTrainedPersonal( player );

        switch( type )
        {
            case AttackType::Primary:
            {
                miss = this.Hit( tr, AttackType::Primary, hit );

                if( miss )
                {
                    switch( RandomUint(1) )
                    {
                        case 0: this.PlaySound( "bts_rc/weapons/sledge_miss1.wav" ); break;
                        case 1: this.PlaySound( "bts_rc/weapons/sledge_miss2.wav" ); break;
                    }

                    switch( RandomUint(2) )
                    {
                        case 0: this.PlayAnim( WeaponSledgeHammerAnim::Attack1Miss, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
                        case 1: this.PlayAnim( WeaponSledgeHammerAnim::Attack2Miss, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
                        case 2: this.PlayAnim( WeaponSledgeHammerAnim::Attack3Miss, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
                    }
                }
                else
                {
                    if( this.IsFlesh(hit) )
                    {
                        switch( RandomUint(2) )
                        {
                            case 0: this.PlaySound( "bts_rc/weapons/sledge_hit1.wav" ); break;
                            case 1: this.PlaySound( "bts_rc/weapons/sledge_hit2.wav" ); break;
                            case 2: this.PlaySound( "weapons/pwrench_hitbod3.wav" ); break;
                        }
                    }
                    else if( this.IsBrush(hit) )
                    {
                        switch( RandomUint(1) )
                        {
                            case 0: this.PlaySound( "bts_rc/weapons/sledge_hitwall1.wav" ); break;
                            case 1: this.PlaySound( "bts_rc/weapons/sledge_hitwall2.wav" ); break;
                        }
                    }

                    switch( RandomUint(2) )
                    {
                        case 0: this.PlayAnim( WeaponSledgeHammerAnim::Attack1Hit, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
                        case 1: this.PlayAnim( WeaponSledgeHammerAnim::Attack2Hit, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
                        case 2: this.PlayAnim( WeaponSledgeHammerAnim::Attack3Hit, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
                    }
                }
                break;
            }
            case AttackType::Secondary:
            {
                // We just started charging
                if( m_WhackState == WhackState::Holding )
                {
                    StartCharge( player );
                    this.PlayAnim( WeaponSledgeHammerAnim::AttackBigWind, PLAYER_ANIM::PLAYER_ATTACK1 );
                    return;
                }

                // Released
                BurnEnergy( player );
                StopChargeSound();

                // weapons::Hit reads the damage from the config, so swap it for this swing only
                float base_damage = gpWeaponSledgeHammerConfig.secondary_damage;
                gpWeaponSledgeHammerConfig.secondary_damage = GetChargeDamage();
                miss = this.Hit( tr, AttackType::Secondary, hit );
                gpWeaponSledgeHammerConfig.secondary_damage = base_damage;

                this.PlayAnim( ( miss ? WeaponSledgeHammerAnim::AttackBigMiss : WeaponSledgeHammerAnim::AttackBigHit ), PLAYER_ANIM::PLAYER_ATTACK1 );

                if( miss )
                {
                    this.PlaySound( "weapons/bts_rc/weapons/sledge_miss2.wav" );
                }
                else if( this.IsFlesh(hit) )
                {
                    switch( RandomUint(1) )
                    {
                        case 0: this.PlaySound( "bts_rc/weapons/sledge_hit1.wav" ); break;
                        case 1: this.PlaySound( "weapons/pwrench_big_hitbod2.wav" ); break;
                    }
                }
                else if( this.IsBrush(hit) )
                {
                    switch( RandomUint(1) )
                    {
                        case 0: this.PlaySound( "bts_rc/weapons/sledge_hitwall1.wav" ); break;
                        case 1: this.PlaySound( "bts_rc/weapons/sledge_hitwall2.wav" ); break;
                    }
                }

                break;
            }
            case AttackType::Tertiary:
            {
                return;
            }
        }

        // The hard reset: long recovery from the config
        this.SetCooldown( is_trained_personal, miss, type );

        if( type == AttackType::Secondary )
            DelayRegen( self.m_flNextSecondaryAttack );

        if( !miss )
            weapons::TraceEffects(tr);
    }

    float Idle() override
    {
        switch( RandomUint(2) )
        {
            case 0: this.PlayAnim( WeaponSledgeHammerAnim::Idle1 ); return 2.69f;
            case 1: this.PlayAnim( WeaponSledgeHammerAnim::Idle2 ); return 5.33f;
            case 2: default: break;
        }

        this.PlayAnim( WeaponSledgeHammerAnim::Idle3 );
        return 5.33f;
    }
}
