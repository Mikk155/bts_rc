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

final class ASDeathDropConfig : IConfigurable
{
    weakref<Logger> m_Logger = Logger::Register( "deathdrop" );

    dictionary m_Monsters;

    const string& GetName() const override {
        return "deathdrop";
    }

    const string GetSchema() const override {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Death drop",
            "description": "Entity classname to spawn. Empty string means no drop chance. 'grenade' is a special name and will spawn a timed grenade.",
            "allOf":
            [
                "IConfigurable"
            ],
            "properties":
            {
                "zscientist": { "type": "array", "items": { "type": "string" } },
                "zsecurity": { "type": "array", "items": { "type": "string" } },
                "zworker": { "type": "array", "items": { "type": "string" } },
                "zmedic": { "type": "array", "items": { "type": "string" } },
                "ztorch": { "type": "array", "items": { "type": "string" } },
                "zhecu": { "type": "array", "items": { "type": "string" } },
                "zblop": { "type": "array", "items": { "type": "string" } },
                "gonome": { "type": "array", "items": { "type": "string" } },
                "gonomeb": { "type": "array", "items": { "type": "string" } },
                "gonomew": { "type": "array", "items": { "type": "string" } },
                "gonomeh": { "type": "array", "items": { "type": "string" } },
                "zhev": { "type": "array", "items": { "type": "string" } },
                "zcleansuit": { "type": "array", "items": { "type": "string" } },
                "Marine": { "type": "array", "items": { "type": "string" } },
                "Medic": { "type": "array", "items": { "type": "string" } },
                "Torch": { "type": "array", "items": { "type": "string" } },
                "Sniper": { "type": "array", "items": { "type": "string" } },
                "Blackops": { "type": "array", "items": { "type": "string" } },
                "Fassn": { "type": "array", "items": { "type": "string" } },
                "robot": { "type": "array", "items": { "type": "string" } },
                "friendly": { "type": "array", "items": { "type": "string" } }
            }
        }""";
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        if( !bool( config[ "active" ] ) || !g_MapConfig.MapLoading )
            return false;

        array<string> specialEntNames = {
            "grenade",
            "flashbang"
        };

        CustomKeyValues::Register( "$s_deathdrop" );
        CustomKeyValues::Register( "$i_deathdrop" );

        const auto listNames = config.Keys;
        uint size = listNames.length();

        for( uint ui = 0; ui < size; ui++ )
        {
            string listName = listNames[ui];

            if( listName == "active" )
                continue;

            array<string> arr;
            auto@ listObject = config[ listName ];
            uint listLength = listObject.Length();

            if( m_Logger.get() !is null && m_Logger.get().debug.active )
                m_Logger.get().debug( "Adding {} drops for \"{}\"", { listLength, listName } );

            for( uint uie = 0; uie < listLength; uie++ )
            {
                string itemName = string( listObject[ uie ] );

                // Precache
                if( g_MapConfig.MapLoading )
                {
                    if( !itemName.IsEmpty() && specialEntNames.find( itemName ) < 0 )
                    {
                        CBaseEntity@ ent = g_EntityFuncs.CreateEntity( itemName, null, false );

                        if( ent is null && m_Logger.get() !is null && m_Logger.get().error.active )
                            m_Logger.get().error( "Invalid entity named \"{}\" at death drop config!", { itemName } );

                        ent.Precache();
                        g_EntityFuncs.Remove( ent );
                    }
                }

                arr.insertLast( itemName );
            }

            @m_Monsters[ listName ] = arr;

            // Just debug
            if( m_Logger.get() !is null && m_Logger.get().trace.active )
            {
                dictionary count;
                for( uint uilog = 0; uilog < arr.length(); uilog++ )
                {
                    string name = string( arr[uilog] );
                    count[ name ] = int( count[ name ] ) + 1;
                }

                auto dropsCountKeys = count.getKeys();
                for( uint uilog = 0; uilog < dropsCountKeys.length(); uilog++ )
                {
                    string name = dropsCountKeys[uilog];
                    m_Logger.get().trace( "\"{}\" {} percent of droping {}.", { listName, ( 100.0f / arr.length() ) * int( count[name] ), ( name.IsEmpty() ? "nothing" : name ) } );
                }
            }
        }

        @gpDeathDrop = this;

        return true;
    }

    CBaseEntity@ Create( CBaseMonster@ monster )
    {
        if( monster is null || !Server::FreeEdicts(1) )
            return null;

        auto ckv = monster.GetCustomKeyvalues();

        auto ckv_drop = ckv.GetKeyvalue( "$s_deathdrop" );

        if( !ckv_drop.Exists() )
            return null;

        string listName = ckv_drop.GetString();

        string drop;

        if( listName[0] == '#' )
        {
            drop = listName.SubString(1);
        }
        else
        {
            array<string>@ drops;

            if( listName.Find( '.' ) != String::INVALID_INDEX )
            {
                array<string>@ randomListName = listName.Split( '.' );
                listName = randomListName[ Math.RandomLong( 0, randomListName.length() -1 ) ];
            }

            if( !m_Monsters.get( listName, @drops ) )
            {
                if( m_Logger.get() !is null && m_Logger.get().warning.active )
                    m_Logger.get().warning( "monster \"{}\" couldn't retrieve list with name \"{}\" at {}", { monster.GetClassname(), listName, monster.GetOrigin().ToString() } );
                return null;
            }

            if( drops is null || drops.length() <= 0 )
                return null;

            drop = drops[ Math.RandomLong( 0, drops.length() - 1 ) ];
        }

        if( drop.IsEmpty() )
            return null;

        Vector origin = monster.Center(), angles;

        auto ckv_attachment = ckv.GetKeyvalue( "$i_deathdrop" );

        if( ckv_attachment.Exists() )
            monster.GetAttachment( ckv_attachment.GetInteger(), origin, angles );

        if( m_Logger.get() !is null && m_Logger.get().debug.active )
            m_Logger.get().debug( "monster \"{}\" droping {} at {} ", { monster.GetClassname(), drop, origin.ToString() } );

        if( drop == "grenade" )
        {
            auto timed = g_EntityFuncs.ShootTimed( monster.pev, origin, Vector( 0, 0, -90 ), Math.RandomFloat( 1.5, 5.5 ) );
            return timed;
        }

        if( drop == "flashbang" )
        {
            auto timed = g_EntityFuncs.ShootTimed( monster.pev, origin, Vector( 0, 0, -90 ), 10.0f );
            FlashbangGrenade::Create( timed, Math.RandomFloat( 0.1f, FlashbangGrenade::detonate_time ) );
            return timed;
        }

        CBaseEntity@ item = g_EntityFuncs.Create( drop, origin, angles, false, monster.edict() );

        if( item !is null )
        {
            item.pev.spawnflags |= 1024; // no more respawn
        }

        return @item;
    }
}

ASDeathDropConfig@ gpDeathDrop = null;
