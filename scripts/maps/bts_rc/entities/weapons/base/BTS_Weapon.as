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

enum AttackType
{
    Primary = 0,
    Secondary,
    Tertiary
};

// Base class for all weapons
abstract class BTS_Weapon : ScriptBasePlayerWeaponEntity
{
    ASWeaponConfig@ get_config()
    {
        if( g_WeaponsConfig.m_Logger.get() !is null && g_WeaponsConfig.m_Logger.get().critical.active )
            g_WeaponsConfig.m_Logger.get().critical( "{} does not override ASWeaponConfig@ BTS_Weapon::get_config()", { self.GetClassname() } );
        return null;
    }

    CBasePlayer@ m_owner = null;

    /// Get the player owning this weapon
    CBasePlayer@ get_owner()
    {
        if( m_owner is null || m_owner !is self.m_hPlayer.GetEntity() )
        {
            @m_owner = cast<CBasePlayer>( self.m_hPlayer.GetEntity() );
        }
        return @m_owner;
    }

    // Get the CBasePlayerWeapon instance of this class
    CBasePlayerWeapon@ get_Entity()
    {
        return self;
    }

    void Spawn()
    {
        self.m_iDefaultAmmo = 0;
        self.m_iDefaultSecAmmo = Math.clamp( 0, this.config.secondary_maxammo, Math.RandomLong( this.config.secondary_default_ammo[0], this.config.secondary_default_ammo[1] ) );

        g_EntityFuncs.SetModel( self, this.config.world_model );
        self.FallInit();
    }

    bool Deploy()
    {
        bool deployed = weapons::Deploy( self, this.owner, this.config );

        if( deployed )
            this.config.WeaponDeploy( this.owner, self, GetCharacter( this.owner ) );

        return deployed;
    }

    bool GetItemInfo( ItemInfo& out info ) // disable-line W119
    {
        info.iMaxAmmo1 = this.config.primary_maxammo;
        info.iAmmo1Drop = this.config.primary_dropammo;
        info.iMaxAmmo2 = this.config.secondary_maxammo;
        info.iAmmo2Drop = this.config.secondary_dropammo;
        info.iMaxClip = this.config.max_clip;
        info.iSlot = this.config.slot;
        info.iPosition = this.config.position;
        info.iWeight = this.config.weight;
        info.iId = g_ItemRegistry.GetIdForName( self.pev.classname );
        info.iFlags = this.config.flags;
        return true;
    }

    // Called on weapon idle. return the next call time
    float Idle()
    {
        return 60.0f;
    }

    void WeaponIdle() // disable-line W119
    {
        if( self.m_flTimeWeaponIdle < g_Engine.time )
        {
            self.m_flTimeWeaponIdle = g_Engine.time + Idle();
        }
    }

    bool AddToPlayer( CBasePlayer@ player )
    {
        if( !BaseClass.AddToPlayer( player ) )
            return false;

        NetworkMessage msg( MSG_ONE, NetworkMessages::WeapPickup, player.edict() );
            msg.WriteLong( g_ItemRegistry.GetIdForName( self.pev.classname ) );
        msg.End();

        return true;
    }

    protected array<CScheduledFunction@> __Callbacks__;

    // Use g_Scheduler.SetTimeout as value and the resulting callback object will be stored in the weapon base and cleared if the weapon is removed or holstered
    void StartSchedule( CScheduledFunction@ value )
    {
        __Callbacks__.insertLast( @value );
    }

    void ClearTimerList()
    {
        uint length = __Callbacks__.length();

        for( uint ui = 0; ui < length; ui++ )
        {
            auto callback = __Callbacks__[ui];

            if( callback !is null )
            {
                g_Scheduler.RemoveTimer( @callback );
            }
        }

        __Callbacks__.resize(0);
    }

    void UpdateOnRemove()
    {
        ClearTimerList();
        BaseClass.UpdateOnRemove();
    }

    void Holster( int skiplocal = 0 )
    {
#if FALSE
        if( this.config.animation_holster > -1 )
        {
            this.PlayAnim( this.config.animation_holster );
        }

        string buffer;
        snprintf( buffer, "Active weapon: %1 Holster weapon: %2\n",
            this.owner.m_hActiveItem.GetEntity().pev.classname, string( self.pev.classname ) );
        g_PlayerFuncs.ClientPrint( this.owner, HUD_PRINTTALK, buffer );
#endif
        ClearTimerList();
        BaseClass.Holster( skiplocal );
    }

    // Set weapon cooldown
    void SetCooldown( bool is_trained_personal, AttackType type )
    {
        weapons::SetCooldown( self, this.owner, config.GetCooldown( is_trained_personal, type ) );
    }

    // Updates pev.body and returns it
    const int get_body() property
    {
        return this.config.WeaponBody( this.owner, self, GetCharacter( this.owner ) );
    }

    // Updates pev.body and returns it
    const int bodygroup( int group, int ibody )
    {
        return this.config.WeaponBody( group, ibody, this.owner, self, GetCharacter( this.owner ) );
    }

    // Play the given animation for this weapon. if player_anim is other than PLAYER_DIE it is set.
    void PlayAnim( uint8 animation, PLAYER_ANIM player_anim = PLAYER_ANIM::PLAYER_DIE )
    {
        self.SendWeaponAnim( animation, 0, this.body );

        if( player_anim != PLAYER_ANIM::PLAYER_DIE )
            this.owner.SetAnimation( player_anim );
    }

    // Force a sequence type animation on the player
    void ForcePlayerAnim( int iStandSequence, int iDuckSequence )
    {
        int iGaitSequence;

        auto player = this.owner;

        switch( player.m_Activity )
        {
            case ACT_HOVER:
            case ACT_SWIM:
            case ACT_HOP:
            case ACT_LEAP:
            case ACT_DIESIMPLE:
                break;
            default:
                iGaitSequence = player.pev.gaitsequence;
                player.m_Activity = ACT_RELOAD;
                player.pev.sequence = ( ( player.pev.flags & FL_DUCKING ) != 0 ) ? iDuckSequence : iStandSequence;
                player.pev.gaitsequence = iGaitSequence;
                player.pev.frame = 0.0f;
                player.ResetSequenceInfo();
                break;
        }
    }

    protected uint8 __last_random__ = 0;

    // Get a random number between 0 and max. if RandomUint was called before the result will be stored in __last_random__ to avoid repeating the same number in a row
    uint8 RandomUint( uint8 max )
    {
        if( max == 0 )
        {
            if( g_WeaponsConfig.m_Logger.get() !is null && g_WeaponsConfig.m_Logger.get().critical.active )
                g_WeaponsConfig.m_Logger.get().critical( "RandomUint called with an argument of zero!" );
            return 0;
        }

        uint8 rand;

        do{ rand = Math.RandomLong( 0, max ); }
        while( rand == this.__last_random__ );

        this.__last_random__ = rand;

        return rand;
    }

    // Play the given sound uses EmitSoundDyn at the player location
    void PlaySound( const string&in soundName, float volume = 1.0f, int pitch = PITCH_NORM, float attenuation = ATTN_NORM, SOUND_CHANNEL channel = SOUND_CHANNEL::CHAN_WEAPON )
    {
        CBasePlayer@ player = this.owner;
        edict_t@ source = ( player !is null ) ? player.edict() : self.edict();
        g_SoundSystem.EmitSoundDyn( source, channel, soundName, volume, attenuation, 0, pitch );
    }

    /// Call after decrementing clip or ammo to notify HEV users of depletion
    void CheckDepletedAmmo( int ammoType )
    {
        bool isSecondary = ( ammoType == self.m_iSecondaryAmmoType );
        if( ( isSecondary || self.m_iClip <= 0 ) && this.owner.m_rgAmmo( ammoType ) <= 0 && util::IsHEV( this.owner ) )
            this.owner.SetSuitUpdate( "!HEV_AMO0", false, 0 );
    }

    /// Returns true if the reload was initiated, false if conditions aren't met
    bool ShouldReload( int iAnim, float flTime ) // disable-line W119
    {
        if( self.m_iClip == config.max_clip || this.owner.m_rgAmmo( self.m_iPrimaryAmmoType ) <= 0 )
            return false;

        self.DefaultReload( config.max_clip, iAnim, flTime, this.body );
        self.m_flTimeWeaponIdle = g_Engine.time + flTime;
        return true;
    }

    // weapon attack
    void Attack( CBasePlayer@ player, AttackType type )
    {
    }

    // Return whatever this is a solid entity or worldspawn
    bool IsBrush( CBaseEntity@ hit )
    {
        return true;
    }

    // Return whatever this is a flesh body
    bool IsFlesh( CBaseEntity@ hit )
    {
        return ( hit !is null && hit.pev.takedamage > DAMAGE_NO && ( hit.IsMonster() || hit.IsPlayer() ) && hit.Classify() != CLASS_MACHINE );
    }

    private void __Attack__( AttackType type )
    {
        Attack( this.owner, type );
    }

    void PrimaryAttack()
    {
        __Attack__( AttackType::Primary );
    }

    void SecondaryAttack()
    {
        __Attack__( AttackType::Secondary );
    }

    void TertiaryAttack()
    {
        __Attack__( AttackType::Tertiary );
    }
}
