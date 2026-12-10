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

// Shared functions
#include "base/shared/Accuracy"
#include "base/shared/bullet"
#include "base/shared/Deploy"
#include "base/shared/Hit"
#include "base/shared/Kickback"
#include "base/shared/SetCooldown"
#include "base/shared/TraceEffects"

// Base
#include "config/ASWeaponConfig"
#include "config/ASWeaponLaserConfig"
#include "config/ASWeaponLightConfig"
#include "config/ASWeaponScopeLightConfig"

#include "base/BTS_FireWeapon"
#include "base/BTS_MeleeCharge"
#include "base/BTS_MeleeWeapon"
#include "base/BTS_ThrowableWeapon"
#include "base/BTS_Weapon"
#include "base/IPickable"

// Melee
#include "Melee/axe"
#include "Melee/knife"
#include "Melee/pipe"
#include "Melee/poolstick"
#include "Melee/screwdriver"
#include "Melee/crowbar"
#include "Melee/pipewrench"
#include "Melee/broom"
#include "Melee/spanner"
#include "Melee/sledgehammer"

// Special
#include "Special/medkit"
#include "Special/flashlight"

// Pistols
#include "Pistols/beretta"
#include "Pistols/eagle"
#include "Pistols/glock"
#include "Pistols/glock17f"
#include "Pistols/glock18"
#include "Pistols/glocksd"
#include "Pistols/sw637"
#include "Pistols/python"

// Submachine guns
#include "SMGs/mp5"
#include "SMGs/mp5gl"
#include "SMGs/uzi"
#include "SMGs/uzisd"

// Rifles and machine guns
#include "Rifles/m4"
#include "Rifles/m4sd"
#include "Rifles/m16"
#include "Rifles/m16sd"
#include "Rifles/sniperrifle"
#include "Rifles/saw"
#include "Rifles/sawsd"

// Shotguns
#include "Shotguns/shotgun"
#include "Shotguns/sbshotgun"

// Explosives and flares
#include "Explosives/m79"
#include "Explosives/handgrenade"
#include "Explosives/flare"
#include "Explosives/flaregun"
#include "Explosives/chemlight"

// Special firearms
#include "Special/xbow"
#include "Special/flamethrower"
#include "Special/protogauss"

final class ASGlobalWeaponConfig : IConfigurable
{
    /** @brief Logger shared by all weapon entities and weapon configuration. */
    weakref<Logger> m_Logger = Logger::Shared( "weapons" );

    bool display_weapon_info;
    bool melee_weapons_pull;
    float melee_weapons_pull_force;
    bool infinite_ammo;
    bool melee_weapons_push;
    float melee_weapons_push_force;
    bool blood_splash;
    bool sparks_splash;
    bool m249_knockback;
    int flashlight_maxcarry;
    int fire_damage;
    float fire_duration;
    string[] melee_weapons_push_monsters;

    const string& GetName() const override
    {
        return "weapons";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Weapons config",
            "description": "Global weapon-related gameplay modifiers.",
            "properties":
            {
                "display_weapon_info":
                {
                    "type": "boolean",
                    "description": "Display on HUD weapon name & classname when deploy"
                },
                "melee_weapons_pull":
                {
                    "type": "boolean",
                    "description": "Allow melee weapons to pull allied players."
                },
                "infinite_ammo":
                {
                    "type": "boolean",
                    "description": "Weapons has infinite ammo. made for testing firing."
                },
                "melee_weapons_pull_force":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Force of push if melee_weapons_pull is true"
                },
                "melee_weapons_push":
                {
                    "type": "boolean",
                    "description": "Allow melee weapons to push enemies."
                },
                "melee_weapons_push_force":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Force of push if melee_weapons_push is true"
                },
                "melee_weapons_push_monsters":
                {
                    "type": "array",
                    "description": "Monster classnames that receive the airborne melee launch behavior.",
                    "items":
                    {
                        "type": "string",
                        "minLength": 1
                    },
                    "uniqueItems": true
                },
                "blood_splash":
                {
                    "type": "boolean",
                    "description": "Enable extra blood effects on hit."
                },
                "sparks_splash":
                {
                    "type": "boolean",
                    "description": "Enable spark effects when hitting armored enemies."
                },
                "m249_knockback":
                {
                    "type": "boolean",
                    "description": "Enable M249 SAW knockback recoil pushing the player backward."
                },
                "flashlight_maxcarry":
                {
                    "type": "integer",
                    "minimum": 0,
                    "description": "Quantity of ammo carry for flashlight weapons"
                },
                "fire_damage":
                {
                    "type": "integer",
                    "minimum": 1,
                    "description": "Fire damage per second"
                },
                "fire_duration":
                {
                    "type": "number",
                    "minimum": 1,
                    "description": "Duration of fire burning"
                },
                "item_remap":
                {
                    "type": "object",
                    "description": "Modify how items are replaced in the map",
                    "additionalProperties":
                    {
                        "type": "string",
                        "description": "Key names are item classnames to replace to the value names"
                    }
                }
            }
        }""";
    }

    dictionary Interfaces;

    ASWeaponConfig@ GetContext( const string&in name )
    {
        return cast<ASWeaponConfig@>( this.Interfaces[ name ] );
    }

    const array<string>@ WeaponNames()
    {
        return @this.Interfaces.getKeys();
    }

    array<ItemMapping@> ItemMappingList(0);

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.display_weapon_info = ( g_Debug || bool( config[ "display_weapon_info" ] ) );
        this.melee_weapons_pull = bool( config[ "melee_weapons_pull" ] );
        this.melee_weapons_pull_force = int( config[ "melee_weapons_pull_force" ] );
        this.melee_weapons_push = bool( config[ "melee_weapons_push" ] );
        this.melee_weapons_push_force = int( config[ "melee_weapons_push_force" ] );
        this.sparks_splash = bool( config[ "sparks_splash" ] );
        this.blood_splash = bool( config[ "blood_splash" ] );
        this.m249_knockback = bool( config[ "m249_knockback" ] );
        this.flashlight_maxcarry = int( config[ "flashlight_maxcarry" ] );
        this.fire_damage = int( config[ "fire_damage" ] );
        this.fire_duration = int( config[ "fire_duration" ] );
        this.infinite_ammo = bool( config[ "infinite_ammo" ] );

        this.melee_weapons_push_monsters.resize( 0 );
        meta_api::json::v2::json@ monstersPush = config[ "melee_weapons_push_monsters" ];
        uint lengthPush = monstersPush.Length();

        for( uint ui = 0; ui < lengthPush; ui++ )
        {
            melee_weapons_push_monsters.insertLast( string( monstersPush[ui] ) );
        }

        // ItemMapping stuff
        meta_api::json::v2::json@ remaps = config[ "item_remap" ];
        const array<string>@ remaps_from = remaps.Keys;
        const uint length = remaps.Length();
        this.ItemMappingList.resize(0);

        for( uint ui = 0; ui < length; ui++ )
        {
            string classFrom = remaps_from[ui];
            string classTo = string( remaps[ classFrom ] );

            ItemMapping@ remap = ItemMapping( classFrom, classTo );
            this.ItemMappingList.insertLast( remap );

            if( m_Logger.get() !is null && m_Logger.get().info.active )
                m_Logger.get().info( "Adding ItemMapping \"{}\" -> \"{}\"", { remap.From, remap.To } );
        }

        g_ClassicMode.SetItemMappings( this.ItemMappingList );
        g_ClassicMode.ForceItemRemap( true );

        // Free object
        // this.ItemMappingList.resize(0);
        // Or not? Sven coop epic design again: SetItemMappings is not making a copy.

        if( g_MapConfig.MapLoading )
        {
            CustomKeyValues::Register( "$i_spark_color" );
            CustomKeyValues::Register( "$i_spark_hitgroup" );
            CustomKeyValues::Register( "$i_bloodcolor" );
            CustomKeyValues::Register( "$f_flame_inmune" );

            g_CustomEntityFuncs.RegisterCustomEntity( "env_flame", "env_flame" );

            RegisterCommand( "infinite", "<int 0/1 (optional)>", "Toggle infinite ammunition mode",
                @CommandCallback( function( CBasePlayer@ player, array<string>@ arguments )
                {
                    if( arguments !is null && arguments.length() > 0 )
                        g_WeaponsConfig.infinite_ammo = ( atoi( arguments[0] ) != 0 );
                    else
                        g_WeaponsConfig.infinite_ammo = !g_WeaponsConfig.infinite_ammo;
                    g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Infinite ammo has been " + ( g_WeaponsConfig.infinite_ammo ? "activated\n" : "deactivated\n" ) );
                } ), true, "ammo" );
        }

        return true;
    }
}

ASGlobalWeaponConfig g_WeaponsConfig;
