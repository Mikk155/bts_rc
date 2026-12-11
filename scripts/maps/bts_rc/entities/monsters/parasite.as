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

final class ASParasite : EntityOverriden, IConfigurable
{
    dictionary@ parasite_template =
    {
        { "bloodcolor", "-1" },
        { "classname", "monster_headcrab" },
        { "health", "30" },
        { "soundlist", "../bts_rc/parasite.txt" },
        { "displayname", "Parasite" },
        { "classify", "8" },
        { "$i_puddleskin", "2" },
        { "$i_bloodcolor", "144" },
        { "model", "models/bts_rc/monsters/parasite.mdl" }
    };

    const string& GetName() const override
    {
        return "monster_parasite";
    }

    const string GetSchema() const override
    {
        return String::EMPTY_STRING;
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        if( g_MapConfig.MapLoading )
        {
            CustomKeyValues::Register( "$i_parasite" );
            EntityOverriden::Register( this );
            Entity::Precache( this.parasite_template );
        }

        return true;
    }

    bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster ) override
    {
        if( entity.GetCustomKeyvalues().GetKeyvalue( "$i_parasite" ).GetInteger() == 1 )
        {
            edict_t@ edict = entity.edict();

            const array<string>@ keys = this.parasite_template.getKeys();
            const uint length = keys.length();

            for( uint ui = 0; ui < length; ui++ )
            {
                string key = keys[ui];
                string value = string( this.parasite_template[ key ] );
                g_EntityFuncs.DispatchKeyValue( edict, key, value );
            }

            g_EntityFuncs.DispatchSpawn( edict );

            dictionary@ data = entity.GetUserData();
            @data[ "blood_sprites" ] = ASPurpleBloodSprites;

            return EntityOverriden::AddEntity( entity, monster );
        }

        return false;
    }

    uint TakeDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
    {
        if( ( info.bitsDamageType & DMG_POISON ) != 0 )
            info.flDamage = 0; // Inmune to poison -TODO Just check owner is not attacker/inflictor.
        return EntityOverriden::TakeDamage( index, monster, info );
    }

    uint DealsDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
    {
        CBaseEntity@ victim = info.pVictim;

        if( victim !is null )
        {
            info.bitsDamageType = ( DMG::DMG_DROWN | DMG::DMG_SLASH );

            int damage = int( victim.pev.health - 1 );
            info.flDamage = damage;

            CBasePlayer@ player;

            if( victim.IsPlayer() && ( @player = cast<CBasePlayer@>( victim ) ) !is null )
            {
                player.m_iDrownDmg = damage;
                player.m_iDrownRestored = 0;
            }
        }

        return EntityOverriden::DealsDamage( index, monster, info );
    }
}
