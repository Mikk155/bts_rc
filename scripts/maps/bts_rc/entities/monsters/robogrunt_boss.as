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

final class ASRoboGruntBoss : ASRoboGrunt
{
    const string& GetName() const override {
        return "robo_grunt_boss";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Robot grunt configuration",
            "allOf":
            [
                "ASRoboGruntSchema"
            ],
            "properties":
            {
                "shield_blast_crowd":
                {
                    "type": "number",
                    "minimum": 1,
                    "description": "The shield blast is a crowd-control move. Only use it when at least this many enemies are close, or as a random alternative to a normal melee."
                },
                "shield_melee_range":
                {
                    "type": "number",
                    "minimum": 1,
                    "description": "Distance at which both melee attacks are considered."
                },
                "shield_blast_chance":
                {
                    "type": "number",
                    "minimum": 1,
                    "description": "Chance of using the shield instead of regular melee. RandomUint( <chance> ) == 0. 3 equals ~25% chance, 0 100%"
                },
                "dmg_shield":
                {
                    "type": "number",
                    "minimum": 0.0,
                    "description": "Multiplier for damage dealth on shield hitgroup (15). DMG_BURN, DMG_SLOWBURN, DMG_BLAST skips this."
                },
                "shield_blast_radius":
                {
                    "type": "integer",
                    "minimum": 64,
                    "description": "Shield blast radius."
                },
                "shield_blast_damage":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Shield blast damage."
                },
                "shield_blast_push":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Shield blast push force."
                },
                "shield_blast_range":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Range check for enemies to use shield blast."
                },
                "shield_blast_bonus":
                {
                    "type": "number",
                    "minimum": 1.0,
                    "description": "Shield blast damage multiplier bonus for the amount of targets in shield radius"
                },
                "shield_blast_colours":
                {
                    "type": "array",
                    "description": "Colour ranges used based on count of enemies in range i.e index 3 would be used if 3 enemies in range. if more enemies in range than lists defined it will simply use the last one.",
                    "items":
                    {
                        "type": "array",
                        "description": "[Red, Green, Blue, Alpha]",
                        "minItems": 4,
                        "maxItems": 4,
                        "items": 
                        {
                            "minimum": 1,
                            "maximum": 255,
                            "type": "integer",
                            "description": " 0-255"
                        }
                    }
                }
            }
        }""";
    }

    array<RGBA> shield_blast_colours;
    private float shield_blast_bonus;
    private int shield_blast_range;
    private int shield_blast_push;
    private int shield_blast_radius;
    private int shield_blast_damage;
    private int shield_blast_crowd;
    private int shield_blast_chance;
    private int shield_melee_range;
    private float dmg_shield;
    private int m_iAnimAttack = -1;
    private int m_iAnimSpindown = -1;
    private int m_iAnimShieldStomp = -1;
    private int m_iAnimMeleeAttack = -1;
    private int m_iAnimMeleeAttack2 = -1;

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.dmg_shield = float( config[ "dmg_shield" ] );
        this.shield_blast_radius = int( config[ "shield_blast_radius" ] );
        this.shield_blast_damage = int( config[ "shield_blast_damage" ] );
        this.shield_blast_push = int( config[ "shield_blast_push" ] );
        this.shield_blast_bonus = float( config[ "shield_blast_bonus" ] );
        this.shield_blast_range = int( config[ "shield_blast_range" ] );
        this.shield_blast_crowd = int( config[ "shield_blast_crowd" ] );
        this.shield_blast_chance = int( config[ "shield_blast_chance" ] );
        this.shield_melee_range = int( config[ "shield_melee_range" ] );

        this.shield_blast_colours.resize(0);
        meta_api::json::v2::json@ colours = config[ "shield_blast_colours" ];
        const uint length = colours.Length();

        for( uint ui = 0; ui < length; ui++ )
        {
            meta_api::json::v2::json@ colour = colours[ui];
            this.shield_blast_colours.insertLast( RGBA( int(colour[0]), int(colour[1]), int(colour[2]), int(colour[3]) ) );
        }

        if( g_MapConfig.MapLoading )
        {
            g_SoundSystem.PrecacheSound( "garg/gar_stomp1.wav" );
        }

        return ASRoboGrunt::Register( config );
    }

    bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster ) override
    {
        if( !RegisterRobogrunt( monster, ( string( entity.pev.model ) == "models/bts_rc/monsters/robothwgrunt.mdl" ) ) )
            return false;

        if( this.m_iAnimAttack < 0 )
            this.m_iAnimAttack = monster.LookupSequence( "attack" );

        if( this.m_iAnimSpindown < 0 )
            this.m_iAnimSpindown = monster.LookupSequence( "spindown" );

        if( this.m_iAnimShieldStomp < 0 )
            this.m_iAnimShieldStomp = monster.LookupSequence( "shield_stomp" );

        if( this.m_iAnimMeleeAttack < 0 )
            this.m_iAnimMeleeAttack = monster.LookupSequence( "melee_attack" );

        if( this.m_iAnimMeleeAttack2 < 0 )
            this.m_iAnimMeleeAttack2 = monster.LookupSequence( "melee_attack2" );

        // Arm the periodic stomp check; without this key the melee/blast chain never runs.
        monster.GetUserData()[ "nextstompcheck" ] = g_Engine.time;

        return true;
    }

    uint TakeDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
    {
        if( monster.m_LastHitGroup == 15 )
        {
            TraceResult tr = g_Utility.GetGlobalTrace();

            if( info.pAttacker !is null and info.pAttacker.IsPlayer() )
            {
                NetworkMessage m( MSG_ONE, NetworkMessages::ShieldRic, info.pAttacker.edict() );
                    m.WriteCoord( tr.vecEndPos.x );
                    m.WriteCoord( tr.vecEndPos.y );
                    m.WriteCoord( tr.vecEndPos.z );
                m.End();
            }

            if( ( info.bitsDamageType & ( DMG_BURN | DMG_SLOWBURN | DMG_BLAST ) ) == 0 )
            {
                if( this.dmg_shield > 0.0 )
                    info.flDamage *= this.dmg_shield;
                else
                    info.flDamage = 0;

                return EntityOverridenAction::None;
            }
        }

        return ASRoboGrunt::TakeDamage( index, monster, info );
    }

    CBaseEntity@ CheckTraceHullAttack( CBaseEntity@ attacker, float dist )
    {
        TraceResult tr;
        Math.MakeAimVectors( attacker.pev.angles );

        Vector vecStart = attacker.pev.origin;
        vecStart.z += attacker.pev.size.z * 0.5;
        Vector vecEnd = vecStart + ( g_Engine.v_forward * dist );

        g_Utility.TraceHull( vecStart, vecEnd, dont_ignore_monsters, head_hull, attacker.edict(), tr );

        return g_EntityFuncs.Instance( tr.pHit );
    }

    bool HasMeleeTarget( CBaseMonster@ monster )
    {
        CBaseEntity@ victim = this.CheckTraceHullAttack( monster, shield_melee_range );

        return victim !is null
            && victim !is monster
            && victim.pev.takedamage != DAMAGE_NO
            && victim.pev.FlagBitSet( FL_CLIENT | FL_MONSTER )
            && victim.IsAlive();
    }

    // Base colour comes from the configured list (indexed by nearby enemy count)
    // Then shifts towards the low-health red just like the discharge.
    RGBA GetShieldBlastColor( CBaseMonster@ monster, int enemyCount )
    {
        // Same base as ASRoboGruntGlowColor, but with full alpha for the beam.
        RGBA base = RGBA( 100, 100, 220, 255 );

        const uint coloursCount = this.shield_blast_colours.length();

        if( coloursCount > 0 )
        {
            base = this.shield_blast_colours[ Math.clamp( 0, int( coloursCount ) - 1, enemyCount ) ];
        }

        const float glowProgress = this.GetGlowProgress( monster );

        return RGBA(
            int( base.r + ( ( 255 - base.r ) * glowProgress ) ),
            int( base.g * ( 1.0f - glowProgress ) ),
            int( base.b * ( 1.0f - glowProgress ) ),
            base.a
        );
    }

    void MeleeAttack( CBaseMonster@ monster, bool bKick )
    {
        float flRange = bKick ? this.shield_melee_range : 70;
        float flDamage = bKick ? 15 : 30;

        CBaseEntity@ victim = CheckTraceHullAttack( monster, flRange );

        if( victim !is null )
        {
            victim.TakeDamage( monster.pev, monster.pev, flDamage, DMG_CRUSH );

            if( victim.IsMonster() || victim.IsPlayer() )
            {
                victim.pev.punchangle.z = -18;
                victim.pev.punchangle.x = 5;

                if( bKick )
                    victim.pev.velocity = victim.pev.velocity + g_Engine.v_forward * 400 + g_Engine.v_up * 400;
                else
                    victim.pev.velocity = victim.pev.velocity - g_Engine.v_right * 200;
            }

            switch( RandomUint( 2, monster ) )
            {
                case 0: g_SoundSystem.EmitSoundDyn( monster.edict(), CHAN_WEAPON, "zombie/claw_strike1.wav", VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) ); break;
                case 1: g_SoundSystem.EmitSoundDyn( monster.edict(), CHAN_WEAPON, "zombie/claw_strike2.wav", VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) ); break;
                case 2: g_SoundSystem.EmitSoundDyn( monster.edict(), CHAN_WEAPON, "zombie/claw_strike3.wav", VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) ); break;
            }
        }
        else
        {
            switch( RandomUint( 1, monster ) )
            {
                case 0: g_SoundSystem.EmitSoundDyn( monster.edict(), CHAN_WEAPON, "zombie/claw_miss1.wav", VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) ); break;
                case 1: g_SoundSystem.EmitSoundDyn( monster.edict(), CHAN_WEAPON, "zombie/claw_miss2.wav", VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) ); break;
            }
        }
    }

    uint EntityThink( uint index, CBaseEntity@ entity, CBaseMonster@ monster ) override
    {
        if( !monster.IsAlive() || !monster.m_hEnemy.IsValid() )
            return ASRoboGrunt::EntityThink( index, entity, monster );

        dictionary@ data = monster.GetUserData();

        // Build a single list covering every radius used so the shield blast and the shock discharge can share a unique list build.
        const int nearbyRange = Math.max( this.shock_radius, Math.max( this.shield_blast_range, this.shield_blast_radius ) );
        const array<EHandle>@ nearbyEnemies = this.EnemiesNearby( monster, nearbyRange, 0.5f );

        int nearbyEnemiesCount = 0;
        int meleeEnemiesCount = 0;

        for( uint ui = 0; ui < nearbyEnemies.length(); ui++ )
        {
            EHandle handle = nearbyEnemies[ui];
            CBaseEntity@ nearby = handle.GetEntity();

            if( nearby is null )
                continue;

            const float distance = ( nearby.pev.origin - monster.pev.origin ).Length();

            if( distance <= this.shield_blast_range )
                nearbyEnemiesCount++;

            if( distance <= this.shield_melee_range )
                meleeEnemiesCount++;
        }

        float attackTime;

        if( data.get( "nextkick", attackTime ) && attackTime <= g_Engine.time )
        {
            MeleeAttack( monster, true );
            data.delete( "nextkick" );
        }
        else if( data.get( "nextslam", attackTime ) && attackTime <= g_Engine.time )
        {
            MeleeAttack( monster, false );
            data.delete( "nextslam" );
        }
        else if( data.get( "nextstomp", attackTime ) && attackTime <= g_Engine.time )
        {
            if( monster.pev.sequence == this.m_iAnimShieldStomp )
            {
                float flAdjustedDamage;
                float flDist;
                RGBA beamColor = this.GetShieldBlastColor( monster, nearbyEnemiesCount );

                // Houndeye rings
                {
                    NetworkMessage m( MSG_PAS, NetworkMessages::SVC_TEMPENTITY, monster.pev.origin );
                        m.WriteByte( TE_BEAMCYLINDER );
                        m.WriteCoord( monster.pev.origin.x );
                        m.WriteCoord( monster.pev.origin.y );
                        m.WriteCoord( monster.pev.origin.z + 16 );
                        m.WriteCoord( monster.pev.origin.x );
                        m.WriteCoord( monster.pev.origin.y );
                        m.WriteCoord( monster.pev.origin.z + 16 + this.shield_blast_radius / 0.2 ); // reach damage radius over .3 seconds
                        m.WriteShort( this.shockwave );
                        m.WriteByte( 0 ); // startframe
                        m.WriteByte( 0 ); // framerate
                        m.WriteByte( 2 ); // life
                        m.WriteByte( 16 ); // width
                        m.WriteByte( 0 ); // noise
                        m.WriteByte( beamColor.r ); // r, g, b
                        m.WriteByte( beamColor.g ); // r, g, b
                        m.WriteByte( beamColor.b ); // r, g, b
                        m.WriteByte( beamColor.a ); // brightness
                        m.WriteByte( 0 ); // speed
                    m.End();
                }

                {
                    NetworkMessage m( MSG_PAS, NetworkMessages::SVC_TEMPENTITY, monster.pev.origin );
                        m.WriteByte( TE_BEAMCYLINDER );
                        m.WriteCoord( monster.pev.origin.x );
                        m.WriteCoord( monster.pev.origin.y );
                        m.WriteCoord( monster.pev.origin.z + 16 );
                        m.WriteCoord( monster.pev.origin.x );
                        m.WriteCoord( monster.pev.origin.y );
                        m.WriteCoord( monster.pev.origin.z + 16 + ( this.shield_blast_radius / 2 ) / 0.2 ); // reach damage radius over .3 seconds
                        m.WriteShort( this.shockwave );
                        m.WriteByte( 0 ); // startframe
                        m.WriteByte( 0 ); // framerate
                        m.WriteByte( 2 ); // life
                        m.WriteByte( 16 ); // width
                        m.WriteByte( 0 ); // noise
                        m.WriteByte( beamColor.r ); // r, g, b
                        m.WriteByte( beamColor.g ); // r, g, b
                        m.WriteByte( beamColor.b ); // r, g, b
                        m.WriteByte( beamColor.a ); // brightness
                        m.WriteByte( 0 ); // speed
                    m.End();
                }

                // Reuse the cached EHandle list instead of doing another FindEntityInSphere pass over every entity in the map.
                for( uint ui = 0; ui < nearbyEnemies.length(); ui++ )
                {
                    EHandle handle = nearbyEnemies[ui];
                    CBaseEntity@ pEntity = null;

                    if( !handle.IsValid() || ( @pEntity = handle.GetEntity() ) is null )
                        continue;

                    if( ( pEntity.pev.origin - monster.pev.origin ).Length() > this.shield_blast_radius )
                        continue;

                    if( pEntity is monster )
                        continue;

                    if( nearbyEnemiesCount > 1 )
                        flAdjustedDamage = this.shield_blast_damage + this.shield_blast_damage * ( this.shield_blast_bonus * ( nearbyEnemiesCount - 1 ) );
                    else
                        flAdjustedDamage = this.shield_blast_damage;

                    flDist = ( pEntity.Center() - monster.pev.origin ).Length();

                    flAdjustedDamage -= ( flDist / this.shield_blast_radius ) * flAdjustedDamage;

                    Vector vecAttacker = monster.pev.origin;
                    Vector vecVictim = pEntity.pev.origin;
                    Vector vecVicCurVel;

                    vecAttacker.z = vecVictim.z = 0.0;
                    vecVictim = vecVictim - vecAttacker;

                    float flDistance = vecVictim.Length();
                    if( flDistance <= 0.0f )
                        continue;

                    vecVictim = vecVictim * ( 1.0f / flDistance );

                    vecVicCurVel = pEntity.pev.velocity;
                    vecVictim = vecVictim * this.shield_blast_push;
                    vecVictim.z = vecVictim.Length() * 0.15f;

                    if( !monster.pev.FlagBitSet( FL_ONGROUND ) )
                    {
                        vecVictim = vecVictim * 1.2f;
                        vecVictim.z *= 0.4f;
                    }

                    if( vecVictim.Length() > vecVicCurVel.Length() )
                        pEntity.pev.velocity = vecVictim;
                    if( flAdjustedDamage > 0 )
                        pEntity.TakeDamage( monster.pev, monster.pev, flAdjustedDamage, DMG_SONIC | DMG_ALWAYSGIB );
                }
                data.delete( "nextstomp" );
            }
            else
            {
                monster.ChangeSchedule( monster.GetScheduleOfType( SCHED_COWER ) );
                data[ "nextstomp" ] = g_Engine.time + 0.57;
            }
        }
        else if( data.get( "nextstompcheck", attackTime ) && attackTime <= g_Engine.time )
        {
            data[ "nextstompcheck" ] = g_Engine.time + 0.5f;

            float pendingTime;
            const bool meleePending = data.get( "nextkick", pendingTime ) || data.get( "nextslam", pendingTime );
            const bool meleeAnimating = monster.pev.sequence == this.m_iAnimMeleeAttack
                                    ||  monster.pev.sequence == this.m_iAnimMeleeAttack2;

            float nextStomp;
            const bool stompPending = data.get( "nextstomp", nextStomp ) && nextStomp > g_Engine.time;

            // Never interrupt a melee that is pending or still playing and never start a second move while a blast is already queued.
            if( !stompPending && !meleePending && !meleeAnimating
            &&  monster.pev.sequence != this.m_iAnimShieldStomp
            &&  nearbyEnemiesCount >= 1 )
            {
                // Give melee priority.
                // The blast is reserved for crowds.
                // For small/low targets inside melee range that the melee hull cannot reach (headcrabs)
                // Or as the occasional alternative to a normal melee.
                const bool meleeReachable = this.HasMeleeTarget( monster );
                const bool crowded = nearbyEnemiesCount >= this.shield_blast_crowd;
                const bool unreachableMeleeTarget = meleeEnemiesCount > 0 && !meleeReachable;

                if( crowded || unreachableMeleeTarget || ( meleeReachable && RandomUint( this.shield_blast_chance, monster ) == 0 ) )
                {
                    // The nextstomp handles the animation and the blast.
                    data[ "nextstomp" ] = g_Engine.time;
                }
                else if( monster.pev.sequence == this.m_iAnimAttack || monster.pev.sequence == this.m_iAnimSpindown )
                {
                    // Use the engine's melee schedules so the boss really plays melee_attack / melee_attack2 to the end.
                    const bool bKick = RandomUint( 1, monster ) == 0;

                    monster.ChangeSchedule( monster.GetScheduleOfType( bKick ? SCHED_MELEE_ATTACK1 : SCHED_MELEE_ATTACK2 ) );

                    if( bKick )
                    {
                        data[ "nextkick" ] = g_Engine.time + 0.2f;
                    }
                    else
                    {
                        data[ "nextslam" ] = g_Engine.time + 0.2f;
                    }
                }
            }
        }

        return ASRoboGrunt::EntityThink( index, entity, monster );
    }
}
