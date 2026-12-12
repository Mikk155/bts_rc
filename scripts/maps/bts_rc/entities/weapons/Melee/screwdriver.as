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
*   Sentry Model: Gamit
*   Idea by RaptorSKA, Mikk155 and FaLco
*/

enum WeaponScrewDriverAnim
{
    Idle1 = 0,
    Draw,
    Holster,
    Attack1Hit,
    Attack1Miss,
    Attack2Miss,
    Attack2Hit,
    Attack3Miss,
    Attack3Hit,
    Idle2,
    Idle3
};

// ---- Sentry hacking (alt attack) ----
int   SD_HACK_HITS_REQUIRED = 8;      // alt attack hits needed to fully hack a sentry
float SD_HACK_DISTANCE      = 72.0f;  // reach of the alt attack
float SD_HACK_COOLDOWN      = 0.5f;   // delay between alt attack hits
float SD_HACK_TIMEOUT       = 1.6f;   // seconds without a hit before the hack is aborted
float SD_HACK_BREAK_RANGE   = 128.0f; // walking further than this from the sentry aborts the hack
int   SD_HACK_BAR_SEGMENTS  = 16;     // HUD bar length (16 = 2 segments per hit)
string SD_HACKED_KEY        = "sentry_hacked"; // userdata flag, also read by lasers.as

// Your 3-skin sentry model, under its own file name so no other sentry.mdl can be loaded in its place
string SD_SENTRY_MODEL = "models/bts_rc/monsters/sentry.mdl";

// Only monster_sentry has the 3 skins (HECU / Black Ops / Captured). monster_turret and monster_miniturret have their own
// models without extra skins, so they keep their look when hacked.
bool SD_HasCapturedLook( CBaseEntity@ entity )
{
    return ( entity !is null && entity.GetClassname() == "monster_sentry" );
}

// Put the captured model and skin on a hacked sentry
void SD_ApplyCapturedLook( CBaseEntity@ sentry )
{
    if( !SD_HasCapturedLook( sentry ) )
        return;

    if( string( sentry.pev.model ) != SD_SENTRY_MODEL )
    {
        // SetModel resets the collision box, so keep the old one
        Vector mins = sentry.pev.mins;
        Vector maxs = sentry.pev.maxs;
        g_EntityFuncs.SetModel( sentry, SD_SENTRY_MODEL );
        g_EntityFuncs.SetSize( sentry.pev, mins, maxs );
    }

    sentry.pev.skin = 2; // sentry.mdl skin family: HECU(0) / Black Ops(1) / Captured(2) -- RaptorSKA
}

// Re-applies the look if something else changes it, and reports what changed in the server console
void SD_KeepCapturedLook( EHandle handle, bool reported )
{
    CBaseEntity@ sentry = handle.GetEntity();

    if( sentry is null || !sentry.IsAlive() || !SD_HasCapturedLook( sentry ) )
        return;

    if( sentry.pev.skin != 2 || string( sentry.pev.model ) != SD_SENTRY_MODEL )
    {
        if( !reported )
        {
            g_EngineFuncs.ServerPrint( "[screwdriver] hacked sentry was changed to model " + string( sentry.pev.model ) + " skin " + sentry.pev.skin + ", restoring\n" );
            reported = true;
        }

        SD_ApplyCapturedLook( sentry );
    }

    g_Scheduler.SetTimeout( "SD_KeepCapturedLook", 0.5f, handle, reported );
}

final class ASWeaponScrewDriverConfig : ASWeaponConfig
{
    const string& GetName() const override {
        return "weapon_bts_screwdriver";
    }

    const string& get_player_model() override {
        return "models/bts_rc/weapons/p_screwdriver.mdl";
    }

    const string& get_world_model() override {
        return "models/bts_rc/weapons/w_screwdriver.mdl";
    }

    const string& get_view_model() override {
        return "models/bts_rc/weapons/v_screwdriver.mdl";
    }

    const string& get_animation_extension() override {
        return "crowbar";
    }

    const uint8 get_animation_draw() override {
        return WeaponScrewDriverAnim::Draw;
    }

    void Precache() override
    {
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_miss1.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hitbod1.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hitbod2.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hitbod3.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hit1.wav" );
        g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hit2.wav" );
        g_SoundSystem.PrecacheSound( "buttons/blip1.wav" );
        g_SoundSystem.PrecacheSound( "buttons/button3.wav" );
        g_SoundSystem.PrecacheSound( "buttons/button10.wav" );
        g_SoundSystem.PrecacheSound( "debris/metal1.wav" );
        g_SoundSystem.PrecacheSound( "debris/metal3.wav" );
        g_SoundSystem.PrecacheSound( "debris/metal6.wav" );
        g_Game.PrecacheModel( SD_SENTRY_MODEL );
        ASWeaponConfig::Precache();
    }
}

ASWeaponScrewDriverConfig gpWeaponScrewDriverConfig;

final class weapon_bts_screwdriver : BTS_MeleeWeapon // disable-line W120
{
    ASWeaponConfig@ get_config() override
    {
        return @gpWeaponScrewDriverConfig;
    }

    // ---- Hacking state ----
    private int m_iHackHits = 0;
    private EHandle m_hHackTarget;
    private float m_flHackLastHit = 0.0f;
    private CScheduledFunction@ m_pHackTimer = null;

    void Holster( int skiplocal = 0 ) override
    {
        CancelHack( true );
        BTS_MeleeWeapon::Holster( skiplocal );
    }

    void UpdateOnRemove() override
    {
        CancelHack( true );
        BTS_MeleeWeapon::UpdateOnRemove();
    }

    void Attack( CBasePlayer@ player, AttackType type ) override
    {
        switch( type )
        {
            case AttackType::Tertiary:
                return;
            case AttackType::Secondary:
                // Only the Scientist role knows how to hack sentries (a Scientist wearing a HEV / Hazard suit still counts)
                if( util::GetBaseClass( player ) == Classification::Scientist )
                    HackAttack( player );
                else
                    DenyHack( player );
                return;
        }

        TraceResult tr;
        CBaseEntity@ hit = null;

        bool miss = this.Hit(tr, type, hit);

        bool is_trained_personal = util::IsTrainedPersonal( player );

        this.SetCooldown( is_trained_personal, miss, type );

        switch( RandomUint(2) )
        {
            case 0: PlayAnim( ( miss ? WeaponScrewDriverAnim::Attack1Miss : WeaponScrewDriverAnim::Attack1Hit ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
            case 1: PlayAnim( ( miss ? WeaponScrewDriverAnim::Attack2Miss : WeaponScrewDriverAnim::Attack2Hit ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
            case 2: PlayAnim( ( miss ? WeaponScrewDriverAnim::Attack3Miss : WeaponScrewDriverAnim::Attack3Hit ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
        }

        if( miss )
        {
            this.PlaySound( "bts_rc/weapons/sd_miss1.wav" );
        }
        else
        {
            weapons::TraceEffects(tr);

            if( this.IsFlesh(hit) )
            {
                switch( RandomUint(2) )
                {
                    case 0: PlaySound( "bts_rc/weapons/sd_hitbod3.wav" ); break;
                    case 1: PlaySound( "bts_rc/weapons/sd_hitbod2.wav" ); break;
                    case 2: PlaySound( "bts_rc/weapons/sd_hitbod1.wav" ); break;
                }
            }
            else if( this.IsBrush(hit) )
            {
                switch( RandomUint(1) )
                {
                    case 0: PlaySound( "bts_rc/weapons/sd_hit2.wav" ); break;
                    case 1: PlaySound( "bts_rc/weapons/sd_hit1.wav" ); break;
                }
            }
        }
    }

    // ------------------------------------------------------------------
    //  Sentry hacking
    // ------------------------------------------------------------------

    // Non-scientists: no hack and no swing. Only tell them why when they aim at a hackable sentry.
    void DenyHack( CBasePlayer@ player )
    {
        TraceResult tr;
        Math.MakeVectors( player.pev.v_angle );
        Vector vecSrc = player.GetGunPosition();
        Vector vecEnd = vecSrc + g_Engine.v_forward * SD_HACK_DISTANCE;

        g_Utility.TraceLine( vecSrc, vecEnd, dont_ignore_monsters, player.edict(), tr );

        if( tr.flFraction >= 1.0f )
            g_Utility.TraceHull( vecSrc, vecEnd, dont_ignore_monsters, head_hull, player.edict(), tr );

        CBaseEntity@ hit = null;

        if( tr.pHit !is null )
            @hit = g_EntityFuncs.Instance( tr.pHit );

        if( !IsHackable( hit ) )
            return;

        weapons::SetCooldown( self, player, 1.0f );
        HackHud( "ONLY SCIENTISTS CAN HACK SENTRIES", 1.5f, 255, 50, 50 );
        this.PlaySound( "buttons/button10.wav" );
    }

    bool IsHackable( CBaseEntity@ entity )
    {
        if( entity is null || !entity.IsAlive() )
            return false;

        string classname = entity.GetClassname();


        if( classname != "monster_sentry" && classname != "monster_turret" && classname != "monster_miniturret" )
            return false;


        bool hacked = false;

        if( entity.GetUserData().get( SD_HACKED_KEY, hacked ) && hacked )
            return false;

        return true;
    }

    void HackHud( const string&in text, float hold, int r = 255, int g = 255, int b = 255 )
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

    void UpdateHackHud()
    {
        int filled = ( m_iHackHits * SD_HACK_BAR_SEGMENTS ) / SD_HACK_HITS_REQUIRED;
        string bar = "";

        for( int i = 0; i < SD_HACK_BAR_SEGMENTS; i++ )
            bar += ( i < filled ? "|" : "." );

        int percent = ( m_iHackHits * 100 ) / SD_HACK_HITS_REQUIRED;

        HackHud( "HACKING: [" + bar + "] " + percent + "%", 0.25f, RGBA_SVENCOOP_HUD.r, RGBA_SVENCOOP_HUD.g, RGBA_SVENCOOP_HUD.b );
    }

    // Stop scheduler when *this is destroyed as *this was passed by argument see: https://discord.com/channels/170051548284583937/1495865823208673441/1495865823208673441
    ~weapon_bts_screwdriver()
    {
        this.StopHackTimer();
    }

    void StopHackTimer()
    {
        if( m_pHackTimer !is null && !m_pHackTimer.HasBeenRemoved() )
            g_Scheduler.RemoveTimer( m_pHackTimer );

        @m_pHackTimer = null;
    }

    void ResetHackState()
    {
        StopHackTimer();
        m_iHackHits = 0;
        EHandle none;
        m_hHackTarget = none;
    }

    // Alt attack: one swing = one hack step on the sentry in front of the player
    void HackAttack( CBasePlayer@ player )
    {
        TraceResult tr;
        Math.MakeVectors( player.pev.v_angle );
        Vector vecSrc = player.GetGunPosition();
        Vector vecEnd = vecSrc + g_Engine.v_forward * SD_HACK_DISTANCE;

        g_Utility.TraceLine( vecSrc, vecEnd, dont_ignore_monsters, player.edict(), tr );

        if( tr.flFraction >= 1.0f )
            g_Utility.TraceHull( vecSrc, vecEnd, dont_ignore_monsters, head_hull, player.edict(), tr );

        CBaseEntity@ hit = null;

        if( tr.pHit !is null )
            @hit = g_EntityFuncs.Instance( tr.pHit );

        weapons::SetCooldown( self, player, SD_HACK_COOLDOWN );

        bool hackable = IsHackable( hit );

        switch( RandomUint(2) )
        {
            case 0: PlayAnim( ( hackable ? WeaponScrewDriverAnim::Attack1Hit : WeaponScrewDriverAnim::Attack1Miss ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
            case 1: PlayAnim( ( hackable ? WeaponScrewDriverAnim::Attack2Hit : WeaponScrewDriverAnim::Attack2Miss ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
            case 2: PlayAnim( ( hackable ? WeaponScrewDriverAnim::Attack3Hit : WeaponScrewDriverAnim::Attack3Miss ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
        }

        if( !hackable )
        {
            // Nothing to hack: just a normal swing (no damage). The running hack, if any, times out by itself.
            if( tr.flFraction >= 1.0f )
            {
                this.PlaySound( "bts_rc/weapons/sd_miss1.wav" );
            }
            else
            {
                weapons::TraceEffects( tr );
                this.PlaySound( RandomUint(1) == 0 ? "bts_rc/weapons/sd_hit2.wav" : "bts_rc/weapons/sd_hit1.wav" );
            }
            return;
        }

        // Switched to another sentry: abort the previous one (it wakes up)
        if( m_hHackTarget.GetEntity() !is hit )
        {
            CancelHack( true );
            m_hHackTarget = EHandle( hit );
        }

        m_iHackHits++;
        m_flHackLastHit = g_Engine.time;

        weapons::TraceEffects( tr );
        this.PlaySound( "buttons/blip1.wav", 1.0f, 100 + m_iHackHits * 5 ); // Hacking the mainframe right now buddy -- Arase

        // Own channel (CHAN_ITEM): sounds of one entity on the same channel cut each other off, so the clang never played over the blip
        this.PlaySound( RandomUint(1) == 0 ? "debris/metal1.wav" : "debris/metal3.wav", 1.0f, PITCH_NORM, ATTN_NORM, CHAN_ITEM ); // plays clang metallic sound when hacking

        if( m_iHackHits >= SD_HACK_HITS_REQUIRED )
        {
            CompleteHack();
            return;
        }

        if( m_pHackTimer is null )
            @m_pHackTimer = g_Scheduler.SetInterval( @this, "HackThink", 0.1f, g_Scheduler.REPEAT_INFINITE_TIMES );

        UpdateHackHud();
    }

    // Runs while a hack is in progress: keeps the HUD alive and aborts on timeout / distance / invalid target
    void HackThink()
    {
        CBasePlayer@ player = this.owner;
        CBaseEntity@ sentry = m_hHackTarget.GetEntity();

        if( player is null || !player.IsAlive() || sentry is null || !sentry.IsAlive() )
        {
            CancelHack( true );
            return;
        }

        if( g_Engine.time - m_flHackLastHit > SD_HACK_TIMEOUT
        || ( sentry.pev.origin - player.pev.origin ).Length() > SD_HACK_BREAK_RANGE )
        {
            CancelHack( false );
            return;
        }

        UpdateHackHud();
    }

    // Hack aborted: the sentry activates and stays hostile (classification untouched)
    void CancelHack( bool silent = false )
    {
        CBaseEntity@ sentry = m_hHackTarget.GetEntity();
        bool wasHacking = ( m_iHackHits > 0 );

        ResetHackState();

        if( !wasHacking )
            return;

        if( sentry !is null && sentry.IsAlive() )
            sentry.Use( null, null, USE_ON, 0.0f );

        if( !silent )
        {
            HackHud( "HACK CANCELLED - SENTRY ACTIVATED", 1.5f, 255, 50, 50 );
            this.PlaySound( "buttons/button10.wav" );
        }
    }

    // 8/8: the sentry becomes a player ally
    void CompleteHack()
    {
        CBaseEntity@ sentry = m_hHackTarget.GetEntity();

        ResetHackState();

        if( sentry is null || !sentry.IsAlive() )
            return;

        // Flag read by lasers.as to switch the beam to green
        sentry.GetUserData()[ SD_HACKED_KEY ] = true;

        sentry.SetClassification( CLASS_PLAYER_ALLY );

        // Switch to the "Captured" skin (the model stores its variants as skins, not bodygroups). Sentry only.
        if( SD_HasCapturedLook( sentry ) )
        {
            SD_ApplyCapturedLook( sentry );
            g_Scheduler.SetTimeout( "SD_KeepCapturedLook", 0.5f, EHandle( sentry ), false );
        }

        // CHAN_BODY: not the same channel as the hit clang (CHAN_ITEM) or the success beep (CHAN_WEAPON), or they'd cut each other off
        this.PlaySound( "debris/metal6.wav", 1.0f, PITCH_NORM, ATTN_NORM, CHAN_BODY ); // get hacked ya ASSHOLE -- Arase

        // Forget whoever it was targeting (it might have been the player)
        CBaseMonster@ monster = cast<CBaseMonster@>( sentry );

        if( monster !is null )
        {
            EHandle none;
            monster.m_hEnemy = none;
        }

        // Make sure an ally sentry is actually up and running
        sentry.Use( null, null, USE_ON, 0.0f );

        HackHud( "SENTRY HACKED", 2.0f, 0, 255, 0 );
        this.PlaySound( "buttons/button3.wav" );
    }
}
