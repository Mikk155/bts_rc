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
    Author: Mikk
*/

final class ASAimingLasersConfig : EntityOverriden, IConfigurable
{
    RGBA color;

    const string& GetName() const override
    {
        return "aiming_lasers";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Aiming lasers",
            "description": "Controls laser aiming visuals for monsters.",
            "allOf":
            [
                "IConfigurable"
            ],
            "properties":
            {
                "interval":
                {
                    "title": "Think rate",
                    "type": "number",
                    "minimum": 0.0,
                    "description": "Internal think rate interval. the lower the value the more cpu usage"
                },
                "red":
                {
                    "title": "Red color",
                    "minimum": 0,
                    "maximum": 255,
                    "type": "integer",
                    "description": "Red color of effects"
                },
                "green":
                {
                    "title": "Green color",
                    "minimum": 0,
                    "maximum": 255,
                    "type": "integer",
                    "description": "Green color of effects"
                },
                "blue":
                {
                    "title": "Blue color",
                    "minimum": 0,
                    "maximum": 255,
                    "type": "integer",
                    "description": "Blue color of effects"
                },
                "alpha":
                {
                    "title": "Alpha color",
                    "minimum": 0,
                    "maximum": 255,
                    "type": "integer",
                    "description": "Alpha color of effects"
                }
            }
        }""";
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        if( !bool( config[ "active" ] ) )
            return false;

        this.color = RGBA( int( config[ "red" ] ), int( config[ "green" ] ), int( config[ "blue" ] ), int( config[ "alpha" ] ) );

        if( g_MapConfig.MapLoading )
        {
            EntityOverriden::SetThink( float( config[ "interval" ] ) );
            EntityOverriden::Register( this );
        }

        return true;
    }

    funcdef bool ShouldDraw( CBaseMonster@, CBaseEntity@, Vector&out );

    private ASAimingLasersConfig::ShouldDraw@ pfnTurret = function( CBaseMonster@ monster, CBaseEntity@ enemy, Vector&out endpos )
    {
        if( monster.pev.sequence == 0 )
            return false;

        if( enemy is null )
            return false;

        dictionary@ data = monster.GetUserData();

        bool reverse;

        if( !data.get( "lasers_tu_rev", reverse ) )
        {
            data[ "lasers_tu_rev" ] = reverse = ( Math.RandomLong( 0, 1 ) == 1 );
        }

        int offset;
        if( !data.get( "lasers_tu_offset", offset ) )
        {
            data[ "lasers_tu_offset" ] = offset = Math.RandomLong( 0, 20 );
        }

        if( reverse )
        {
            offset -= 1;

            if( offset <= 0 )
                data[ "lasers_tu_rev" ] = false;
        }
        else
        {
            offset += 1;

            if( offset >= 20 )
            {
                data[ "lasers_tu_rev" ] = true;
            }
        }

        data[ "lasers_tu_offset" ] = offset;

        // Offset of 10 units bellow the eye position
        endpos = enemy.EyePosition() - Vector( Math.RandomFloat(0, 1), Math.RandomFloat(0, 1), offset );

        return true;
    };

    bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster ) override
    {
        if( monster is null )
            return false;

        string classname = monster.GetClassname();

        dictionary@ userData = monster.GetUserData();

        if( "monster_sentry" == classname )
        {
            userData[ "lasers_bone" ] = 5;
            env_flame::SetResistance( monster, 0.70f );
            @userData[ "lasers_callback" ] = this.pfnTurret;
            return EntityOverriden::AddEntity( entity, monster );
        }

        if( "monster_turret" == classname )
        {
            userData[ "lasers_bone" ] = 9;
            env_flame::SetResistance( monster, 0.70f );
            @userData[ "lasers_callback" ] = this.pfnTurret;
            return EntityOverriden::AddEntity( entity, monster );
        }

        if( "monster_miniturret" == classname )
        {
            userData[ "lasers_bone" ] = 3;
            env_flame::SetResistance( monster, 0.70f );
            @userData[ "lasers_callback" ] = this.pfnTurret;
            return EntityOverriden::AddEntity( entity, monster );
        }

        return false;
    }

    protected CSprite@ sprite( Vector &in VecPos, const RGBA &in c )
    {
        CSprite@ spr = g_EntityFuncs.CreateSprite( "sprites/glow01.spr", VecPos, true );

        if( spr !is null )
        {
            spr.AnimateAndDie( 1 / this.interval );
            spr.pev.rendercolor.x = c.r;
            spr.pev.rendercolor.y = c.g;
            spr.pev.rendercolor.z = c.b;
            return @spr;
        }

        return null;
    }

    uint EntityThink( uint index, CBaseEntity@ entity, CBaseMonster@ monster ) override
    {
        if( monster is null || !monster.IsAlive() )
            return EntityOverridenAction::Remove;

        dictionary@ userData = monster.GetUserData();

        ASAimingLasersConfig::ShouldDraw@ callback;

        if( !userData.get( "lasers_callback", @callback ) || callback is null )
            return EntityOverridenAction::Remove;

        Vector vecEnd;
        CBaseEntity@ enemy = monster.m_hEnemy.GetEntity();

        if( !callback( monster, enemy, vecEnd ) )
            return EntityOverridenAction::None;

        // Sentries hacked with the screwdriver (see screwdriver.as) shoot green lasers
        RGBA beam = this.color;
        bool hacked = false;

        if( userData.get( "sentry_hacked", hacked ) && hacked )
            beam = RGBA( 0, 255, 0, this.color.a );

        Vector VecStart;

        int boneController;
        if( userData.get( "lasers_bone", boneController ) )
        {
            monster.GetBonePosition( boneController, VecStart, void );
        }

        TraceResult tr;
        g_Utility.TraceLine( VecStart, vecEnd, dont_ignore_monsters, monster.edict(), tr );

        CSprite@ spr;

        // Glow
        if( ( @spr = sprite( VecStart, beam ) ) !is null )
        {
            spr.pev.rendermode = kRenderGlow;
            spr.pev.renderamt = this.color.a;
        }

        if( ( @spr = sprite( tr.vecEndPos, beam ) ) !is null )
        {
            spr.pev.rendermode = kRenderTransAdd;
            spr.pev.renderamt = this.color.a / 2;

            if( enemy !is null && enemy.IsPlayer() && ( enemy.pev.origin - tr.vecEndPos ).Length() < 64 )
            {
                Player::ScreenFade::Create()
                    .SetPlayer( cast<CBasePlayer@>(enemy) )
                    .SetColor( beam )
                    .SetDuration( 0.1f, this.interval + 0.1f )
                    .SetFlag( FFADE::FFADE_MODULATE )
                    .SetPriority(1)
                .Send();
            }
        }

        int clientInterval = int( this.interval / 0.1f );

        {
            NetworkMessage m( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, VecStart );
                m.WriteByte( TE_DLIGHT );
                m.WriteCoord( VecStart.x );
                m.WriteCoord( VecStart.y );
                m.WriteCoord( VecStart.z );
                m.WriteByte( 8 );   // radius
                m.WriteByte( beam.r );
                m.WriteByte( beam.g );
                m.WriteByte( beam.b );
                m.WriteByte( clientInterval );
                m.WriteByte( 1 );
            m.End();
        }
        {
            NetworkMessage m( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, tr.vecEndPos );
                m.WriteByte( TE_DLIGHT );
                m.WriteCoord( tr.vecEndPos.x );
                m.WriteCoord( tr.vecEndPos.y );
                m.WriteCoord( tr.vecEndPos.z );
                m.WriteByte( 8 );
                m.WriteByte( beam.r );
                m.WriteByte( beam.g );
                m.WriteByte( beam.b );
                m.WriteByte( clientInterval );
                m.WriteByte( 1 );
            m.End();
        }
        {
            NetworkMessage m( MSG_BROADCAST, NetworkMessages::SVC_TEMPENTITY );
                m.WriteByte( TE_BEAMPOINTS );
                m.WriteCoord( VecStart.x );
                m.WriteCoord( VecStart.y );
                m.WriteCoord( VecStart.z );
                m.WriteCoord( tr.vecEndPos.x );
                m.WriteCoord( tr.vecEndPos.y );
                m.WriteCoord( tr.vecEndPos.z );
                m.WriteShort( models::laserbeam );
                m.WriteByte( 0 );
                m.WriteByte( 1 );
                m.WriteByte( clientInterval );
                m.WriteByte( 1 );
                m.WriteByte( 0 );
                m.WriteByte( beam.r );
                m.WriteByte( beam.g );
                m.WriteByte( beam.b );
                m.WriteByte( this.color.a );
                m.WriteByte( 0 );
            m.End();
        }

        return EntityOverridenAction::None;
    }

    bool ShouldThink() override {
        return ( EntityOverriden::ShouldThink() && Server::FreeEdicts(10) );
    }
}
