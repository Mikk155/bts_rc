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

array<string> ASPurpleBloodSprites =
{
    "sprites/bts_rc/zombie_parasite_blood_1.spr",
    "sprites/bts_rc/zombie_parasite_blood_2.spr",
    "sprites/bts_rc/zombie_parasite_blood_3.spr"
};

/*
    Original Author: Nero
    Rewrited by Mikk155 11/12/2026
*/

abstract class ASParasiteBase : IConfigurable, EntityOverriden
{
    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": true,
            "title": "Parasited NPC",
            "description": "Controls the parasited npc templates."
        }""";
    }

    const string& GetName() const override
    {
        return "parasite";
    }

    dictionary templates;
    int m_iPoisonSprite;

    bool Register( meta_api::json::v2::json@ config ) override
    {
        if( !g_MapConfig.MapLoading )
            return true;

        this.m_iPoisonSprite = g_Game.PrecacheModel( "sprites/bts_rc/zombie_parasite_explode.spr" );

        CustomKeyValues::Register( "$i_parasite" );
        EntityOverriden::Register( this );

        const array<string>@ keys = config.Keys;
        const uint length = config.Length();

        for( uint ui = 0; ui < length; ui++ )
        {
            string key = keys[ui];
            dictionary@ obj = {};
            meta_api::json::v2::fmt::ToStringDictionary( config[key], obj, false, false );
            @this.templates[ key ] = obj;
            Entity::Precache( obj );
        }

        return true;
    }

    bool IsValid( CBaseEntity@ entity, CBaseMonster@ monster ) const
    {
        return ( entity.GetCustomKeyvalues().GetKeyvalue( "$i_parasite" ).GetInteger() == 1 );
    }

    bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster ) override
    {
        if( this.IsValid( entity, monster ) )
        {
            edict_t@ edict = entity.edict();

            dictionary@ keyvalues = cast<dictionary@>( templates[ entity.GetClassname() ] );
            const array<string>@ keys = keyvalues.getKeys();
            const uint length = keys.length();

            for( uint ui = 0; ui < length; ui++ )
            {
                string key = keys[ui];
                string value = string( keyvalues[ key ] );
                g_EntityFuncs.DispatchKeyValue( edict, key, value );
            }

            g_EntityFuncs.DispatchSpawn( edict );

            dictionary@ data = entity.GetUserData();
            @data[ "blood_sprites" ] = ASPurpleBloodSprites;

            return EntityOverriden::AddEntity( entity, monster );
        }

        return false;
    }

    private bool lock_cloud = false;

    uint TakeDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
    {
        // Ignore poison cloud damages.
        if( this.lock_cloud )
            info.flDamage = 0;

        return EntityOverridenAction::None;
    }

    uint DealsDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
    {
        // Ignore damage from *this.PoisonCloud
        if( ( info.bitsDamageType & DMG_POISON ) != 0 )
        {
            return EntityOverridenAction::None;
        }

        CBaseEntity@ victim = info.pVictim;

        if( victim !is null )
        {
            info.bitsDamageType = DMG::DMG_SLASH;

            int damage = int( victim.pev.health - 1 );
            info.flDamage = damage;

            CBasePlayer@ player;

            if( victim.IsPlayer() && ( @player = cast<CBasePlayer@>( victim ) ) !is null )
            {
                info.bitsDamageType |= DMG::DMG_DROWN;
                player.m_iDrownDmg = damage;
                player.m_iDrownRestored = 0;
            }
        }

        return EntityOverridenAction::None;
    }

    void PoisonCloud( Vector&in position, Entity&in handle, float duration )
    {
        if( !handle.Valid )
            return;

        auto ckv = handle.toEntity.GetCustomKeyvalues();

        float frequency = ckv.GetKeyvalue( "$f_cloud_frequency" ).GetFloat();
        float damage = ckv.GetKeyvalue( "$f_cloud_damage" ).GetFloat();
        float radius = ckv.GetKeyvalue( "$i_cloud_radius" ).GetFloat();
        int particles = ckv.GetKeyvalue( "$i_cloud_particles" ).GetFloat();

        if( duration >= g_Engine.time )
        {
            g_Scheduler.SetTimeout( @this, "PoisonCloud", frequency, position, handle, duration );
        }

        NetworkMessage m( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, position );
            m.WriteByte( TE_FIREFIELD );
            m.WriteCoord( position.x );
            m.WriteCoord( position.y );
            m.WriteCoord( position.z );
            m.WriteShort( radius );
            m.WriteShort( this.m_iPoisonSprite );
            m.WriteByte( particles );
            m.WriteByte( ( TEFIRE_FLAG_ALLFLOAT | TEFIRE_FLAG_ADDITIVE ) );
            m.WriteByte( int( frequency * 10 ) );
        m.End();

        this.lock_cloud = true;
        g_WeaponFuncs.RadiusDamage( position, handle.toEntvars, handle.toEntvars, damage, radius, CLASS_MACHINE, DMG_POISON | DMG_NEVERGIB );
        this.lock_cloud = false;
    }

    uint Killed( uint index, CBaseMonster@ monster, CBaseEntity@ attacker, bool gibbed ) override
    {
        auto ckv = monster.GetCustomKeyvalues();
        float duration =  ckv.GetKeyvalue( "$f_cloud_duration" ).GetFloat();

/*
        float radius = ckv.GetKeyvalue( "$i_cloud_radius" ).GetFloat();
        float particles = ckv.GetKeyvalue( "$i_cloud_particles" ).GetFloat();

        NetworkMessage m( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, monster.pev.origin );
            m.WriteByte( TE_FIREFIELD );
            m.WriteCoord( monster.pev.origin.x );
            m.WriteCoord( monster.pev.origin.y );
            m.WriteCoord( monster.pev.origin.z );
            m.WriteShort( radius );
            m.WriteShort( this.m_iPoisonSprite );
            m.WriteByte( particles );
            m.WriteByte( ( TEFIRE_FLAG_ALLFLOAT | TEFIRE_FLAG_ADDITIVE ) );
            m.WriteByte( int(duration) );
        m.End();
*/

        this.PoisonCloud( monster.pev.origin, Entity( monster ), g_Engine.time + duration );

        return EntityOverridenAction::Remove;
    }
}

final class ASParasite : ASParasiteBase
{
    bool IsValid( CBaseEntity@ entity, CBaseMonster@ monster ) const override
    {
        return ( ASParasiteBase::IsValid( entity, monster ) && entity.GetClassname() == "monster_headcrab" );
    }
}
