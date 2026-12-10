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


// requested by RaptorSKA -- AraseFiq._

// -TODO Remove if unused.
array<EHandle> gpLivingChemlights(0);

final class ASChemlight : ScriptBaseAnimating
{
    private EHandle m_hOwner;
    private array<EHandle> m_Sprites;
    private float m_flBounceTime;
    RGBA m_Color;

    CSprite@ AllocSprite( const string&in spriteModel )
    {
        CSprite@ sprite = g_EntityFuncs.CreateSprite( spriteModel, self.pev.origin, true );

        sprite.pev.rendercolor[0] = this.m_Color.r;
        sprite.pev.rendercolor[1] = this.m_Color.g;
        sprite.pev.rendercolor[2] = this.m_Color.b;
        sprite.pev.renderamt = this.m_Color.a;

        this.m_Sprites.insertLast( EHandle( sprite ) );

        return sprite;
    }

    void Activate()
    {
        self.pev.solid = SOLID::SOLID_BBOX;
        self.pev.movetype = MOVETYPE::MOVETYPE_BOUNCE;
        self.pev.effects |= EFFECTS::EF_FULLBRIGHT;

        self.pev.nextthink = g_Engine.time;

        SetThink( ThinkFunction( this.ChemlightThink ) );
        SetTouch( TouchFunction( this.ChemlightTouch ) );

        edict_t@ edict = self.edict();

        if( Server::FreeEdicts(10) )
        {
            CSprite@ sprite;

            @sprite = this.AllocSprite( "sprites/glow01.spr" );
            sprite.SetAttachment( edict, 1 );
            sprite.pev.rendermode = RenderModes::kRenderGlow;
            sprite.pev.renderamt = 255;

            @sprite = this.AllocSprite( "sprites/glow01.spr" );
            sprite.SetAttachment( edict, 1 );
            sprite.pev.rendermode = RenderModes::kRenderGlow;
            sprite.pev.renderamt = 50;
            sprite.pev.scale = 2.5;

            // This sprite is deleted at index 3 when HitFloor is called
            @sprite = this.AllocSprite( "sprites/glow01.spr" );
            sprite.SetAttachment( edict, 1 );
            sprite.pev.rendermode = RenderModes::kRenderTransAdd;
            sprite.pev.renderamt = 50;
        }
    }

    void SetOwner( edict_t@ owner )
    {
        if( owner !is null )
            this.m_hOwner = EHandle( g_EntityFuncs.Instance( owner ) );
    }

    // Get real owner or self if invalid.
    CBaseEntity@ get_Owner() property
    {
        if( this.m_hOwner.IsValid() && this.m_hOwner.GetEntity() !is null )
            return this.m_hOwner.GetEntity();
        return self;
    }

    void Spawn()
    {
        g_EntityFuncs.SetModel( self, "models/bts_rc/weapons/w_chemlight.mdl" );
        g_EntityFuncs.SetSize( pev, g_vecZero, g_vecZero );
        self.pev.friction = 0.6f;
        gpLivingChemlights.insertLast( EHandle( self ) );
        this.SetOwner( self.pev.owner );

        CBasePlayer@ owner = cast<CBasePlayer@>( this.Owner );

        ColorMap color;

        if( owner !is null )
        {
            self.pev.colormap = owner.pev.colormap;
            color = owner;
            this.m_Color = color.Top.ToRGBA();
        }
        else
        {
            this.m_Color = RGBA( 0, 250, 50, 100 );
            color.Top = this.m_Color;
            self.pev.colormap = color.ToColormap();
        }

        this.m_Color.a = 100;


        this.Activate();
    }

    void Shutdown()
    {
        SetThink( null );
        SetTouch( null );
        self.pev.nextthink = 0;

        // Kill sprites
        const uint length = this.m_Sprites.length();
        for( uint ui = 0; ui < length; ui++ )
        {
            EHandle handle = this.m_Sprites[ui];
            CBaseEntity@ sprite;

            if( handle.IsValid() && ( @sprite = handle.GetEntity() ) !is null )
                sprite.pev.flags |= FL_KILLME;
        }

        this.m_Sprites.resize(0);

        self.pev.effects &= ~EFFECTS::EF_FULLBRIGHT;
    }

    void UpdateOnRemove()
    {
        this.Shutdown();
    }

    float m_flLastSmoke;
    float m_flLastSpark;

    void ChemlightThink()
    {
        Vector origin;
        Vector angles;
        self.GetAttachment( 0, origin, angles );

        for( int i = 1; i <= g_Engine.maxClients; i++ )
        {
            auto player = g_PlayerFuncs.FindPlayerByIndex(i);

            if( player !is null && player.IsConnected() )
            {
                float lightDuration = Player::ClientPrediction( player, 0.1f, 5.0f );

                NetworkMessage m( MSG_ONE, NetworkMessages::SVC_TEMPENTITY, player.edict() );
                    m.WriteByte( TE_DLIGHT );
                    m.WriteCoord( origin.x );
                    m.WriteCoord( origin.y );
                    m.WriteCoord( origin.z );
                    if( self.pev.waterlevel > WATERLEVEL_FEET ) {
                        m.WriteByte( 9 );
                    }
                    else {
                        m.WriteByte( 10 );
                    }
                    m.WriteByte( this.m_Color.r );
                    m.WriteByte( this.m_Color.g );
                    m.WriteByte( this.m_Color.b );
                    m.WriteByte( Math.min( 255, int( Math.Ceil( lightDuration * 10.0f ) ) ) );
                    if( g_Engine.time > self.pev.dmgtime ) {
                        m.WriteByte( 9 );
                    }
                    else {
                        m.WriteByte( 10 );
                    }
                m.End();
            }
        }

        self.pev.nextthink = g_Engine.time + 0.1f;

        if( g_Engine.time > self.pev.dmgtime )
        {
            this.Shutdown();
        }

        // Stupid ass engine
        if( !Pickable::IsBeingHeld( self ) && self.pev.movetype == MOVETYPE::MOVETYPE_BOUNCE && self.pev.velocity.Length() <= 16 )
        {
            TraceResult tr;
            Vector vecEnd = self.pev.origin;
            vecEnd.z -= 200;
            g_Utility.TraceLine( self.pev.origin, vecEnd, ignore_monsters, self.edict(), tr );
            g_EntityFuncs.SetOrigin( self, tr.vecEndPos );
            this.HitFloor();
        }
    }

    void HitFloor()
    {
        self.pev.velocity = g_vecZero;
        self.pev.solid = SOLID::SOLID_TRIGGER;
        self.pev.movetype = MOVETYPE::MOVETYPE_NONE;
        g_EntityFuncs.SetSize( pev, Vector( -2, -2, -2 ), Vector( 2, 2, 2 ) );

        // Kill non glow sprite after it hits the floor
        if( m_Sprites.length() >= 3 )
        {
            EHandle handle = m_Sprites[2];
            m_Sprites.removeAt(2);

            if( handle.IsValid() && handle.GetEntity() !is null )
                handle.GetEntity().pev.flags |= FL_KILLME;
        }
    }

    float m_lastTouch;

    void ChemlightTouch( CBaseEntity@ other )
    {
        if( this.m_lastTouch > g_Engine.time )
            return;

        this.m_lastTouch = g_Engine.time + 0.2f;

        if( self.pev.owner !is null )
            @self.pev.owner = null;

        if( other is null )
            return;

        TraceResult tr = g_Utility.GetGlobalTrace();

        if( self.pev.movetype != MOVETYPE::MOVETYPE_BOUNCE )
            return;

        if( self.pev.fuser1 > 0.0 )
        {
            self.pev.velocity.x *= self.pev.fuser1;
            self.pev.velocity.y *= self.pev.fuser1;
        }

        // tr = g_Utility.GetGlobalTrace();
        Vector vecDir = self.pev.velocity.Normalize();
        Vector vecNewDir = vecDir - 2.0f * tr.vecPlaneNormal * DotProduct( tr.vecPlaneNormal, vecDir );
        self.pev.angles = Math.VecToAngles( vecNewDir );
        self.pev.angles.z -= 90;
        self.pev.angles.y += 90;

        {
            if( ( self.pev.flags & FL_ONGROUND ) == 0 )
            {
                if( g_Engine.time >= m_flBounceTime )
                {
                    m_flBounceTime = g_Engine.time + Math.RandomFloat( 0.2f, 0.3f );

                    if( tr.flFraction < 1.0f )
                    {
                        if( tr.pHit !is null )
                        {
                            CBaseEntity@ pHit = g_EntityFuncs.Instance( tr.pHit );

                            if( pHit !is null && pHit.IsBSPModel() )
                            {
                                g_SoundSystem.EmitSoundDyn( self.edict(), SOUND_CHANNEL::CHAN_AUTO, "bts_rc/weapons/flare_bounce.wav", VOL_NORM, ATTN_NORM, 0, PITCH_NORM );
                            }
                        }
                    }
                }
            }
        }

        // Touch the floor or is stuck in a monster
        if( ( self.pev.flags & EdictFlags::FL_ONGROUND ) != 0 )
            this.HitFloor();
    }
}

#if FALSE
namespace util
{
    float __ChemlightsCurrentFrame__;
    array<ASChemlight@> __ChemlightsCurrentArray__;

    // Get an array of living env_chemlight entities
    // Handle to util::__ChemlightsCurrentArray__ never return null.
    array<ASChemlight@>@ GetLivingChemlights()
    {
        if( __ChemlightsCurrentFrame__ == g_Engine.time )
            return @__ChemlightsCurrentArray__;

        __ChemlightsCurrentFrame__ = g_Engine.time;
        __ChemlightsCurrentArray__.resize(0);

        uint length = gpLivingChemlights.length();

        for( uint ui = 0; ui < length; ui++ )
        {
            EHandle handle = gpLivingChemlights[ui];

            if( !handle.IsValid() || handle.GetEntity() is null )
            {
                gpLivingChemlights.removeAt(ui);
                ui--; length--;
                continue;
            }

            __ChemlightsCurrentArray__.insertLast( cast<ASChemlight@>( CastToScriptClass( handle.GetEntity() ) ) );
        }

        return @__ChemlightsCurrentArray__;
    }
}
#endif

bool ASMChemlightConfigSchema = g_MapConfig.RegisterSchemaDefinition( "ASMChemlightConfigSchema",
"""{
    "chemlight_duration":
    {
        "type": "integer",
        "minimum": 1,
        "description": "Chemlight duration"
    },
    "chemlight_gravity":
    {
        "type": "number",
        "minimum": 0.0,
        "maximum": 1.0,
        "description": "Chemlight gravity"
    },
    "chemlight_damage":
    {
        "type": "integer",
        "minimum": 0,
        "description": "Chemlight damage hitting enemies"
    },
    "chemlight_bounce_resistance":
    {
        "type": "number",
        "minimum": 0.0,
        "maximum": 1.0,
        "description": "X/Y velocity deduction multiplier every time the chemlight hits something"
    }
}""" );

// mixin for throwing flares
mixin class ASMChemlightConfig
{
    const string& get_chemlight_classname() const property final {
        return "env_chemlight";
    }

    int chemlight_duration;
    float chemlight_gravity;
    int chemlight_damage;
    float chemlight_bounce_resistance;

    void chemlight_register( meta_api::json::v2::json@ json ) final
    {
        this.chemlight_duration = int( json[ "chemlight_duration" ] );
        this.chemlight_gravity = float( json[ "chemlight_gravity" ] );
        this.chemlight_damage = int( json[ "chemlight_damage" ] );
        this.chemlight_bounce_resistance = float( json[ "chemlight_bounce_resistance" ] );

        if( !g_MapConfig.MapLoading || g_CustomEntityFuncs.IsCustomEntity( this.chemlight_classname ) )
            return;

        g_CustomEntityFuncs.RegisterCustomEntity( "ASChemlight", this.chemlight_classname );
    }

    ASChemlight@ chemlight_create( CBaseEntity@ owner, Vector&in origin, Vector&in velocity ) const
    {
        if( owner is null )
        {
            if( g_Logger.get() !is null && g_Logger.get().error.active )
                g_Logger.get().error( "Null owner at ASMChemlightConfig::chemlight_create(CBaseEntity@, Vector&in, Vector&in)" );
            return null;
        }

        CBaseEntity@ entity = g_EntityFuncs.Create( this.chemlight_classname, origin, g_vecZero, true, owner.edict() );

        if( entity is null )
            return null;

        ASChemlight@ chemlight = cast<ASChemlight@>( CastToScriptClass( entity ) );

        if( chemlight is null )
        {
            g_EntityFuncs.Remove( entity );
            return null;
        }

        g_EntityFuncs.DispatchSpawn( entity.edict() );

        chemlight.pev.velocity = velocity;
        chemlight.pev.gravity = this.chemlight_gravity;
        chemlight.pev.angles = Math.VecToAngles( velocity );
        chemlight.pev.dmg = this.chemlight_damage;
        chemlight.pev.fuser1 = this.chemlight_bounce_resistance;
        chemlight.pev.dmgtime = g_Engine.time + this.chemlight_duration;

        NetworkMessage msg( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, chemlight.pev.origin );
            msg.WriteByte( TE_BEAMFOLLOW );
            msg.WriteShort( chemlight.self.entindex() );
            msg.WriteShort( models::laserbeam );
            msg.WriteByte( 20 );
            msg.WriteByte( 4 );
            msg.WriteByte( chemlight.m_Color.r ); // r code trail colour
            msg.WriteByte( chemlight.m_Color.g ); // g code trail colour
            msg.WriteByte( chemlight.m_Color.b ); // b code trail colour, this all follow the same colour as the light
            msg.WriteByte( 200 );
        msg.End();

        return chemlight;
    }
}
