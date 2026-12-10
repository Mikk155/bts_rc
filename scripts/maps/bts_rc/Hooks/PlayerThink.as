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

namespace Hooks
{
    HUDTextParams g_DisplayDataParams;

    void DisplayDataInit()
    {
        g_DisplayDataParams.fxTime = g_DisplayDataParams.fadeinTime = g_DisplayDataParams.fadeoutTime = 0.0f;
        g_DisplayDataParams.holdTime = 0.5f;
        g_DisplayDataParams.x = 0.0f;
        g_DisplayDataParams.y = -1;
    }

    HookReturnCode PlayerThink( CBasePlayer@ player )
    {
        if( player is null || !player.IsConnected() )
            return HOOK_CONTINUE;

        dictionary@ data = player.GetUserData();

        // Some high ping clients are lagged asf and freezed. let's wait until they press a key
        if( !data.exists( "connected" ) )
        {
            if( player.pev.button != 0 )
            {
                data[ "connected" ] = true;
                PlayerInitialized( player, data );
            }
            return HOOK_CONTINUE;
        }

        // HL2-like pickup items.
        // Handle this before any early return so dead players still release whatever they were holding.
        Pickable::__HandlePickups__( player, data );

        auto character = GetCharacter(player);

        // -TODO Move this to a IConfigurable context
        auto aiment = g_Utility.FindEntityForward( player );

        if( aiment !is null && aiment.IsAlive() )
        {
            CBaseMonster@ monster;

            if( aiment.IsMonster() && ( @monster = cast<CBaseMonster@>( aiment ) ) !is null )
            {
                bool isPlayer = monster.IsPlayer();
                bool canSeeMonster = ( ( character !is null && character.IsHEV ) || monster.IRelationship( player ) == R_AL );

                string displayData;

                if( isPlayer )
                {
                    auto targetCharacter = GetCharacter(monster);

                    if( targetCharacter !is null )
                    {
                        displayData.opAddAssign( "[" );
                        displayData.opAddAssign( Classification::ToString( targetCharacter.Classify ) );
                        displayData.opAddAssign( "] " );
                    }

                    displayData.opAddAssign( monster.pev.netname );
                }
                else if( canSeeMonster )
                {
                    string monsterName = monster.m_FormattedName;

                    if( monsterName.IsEmpty() )
                    {
                        monsterName = monster.GetClassname();
                        monsterName = monsterName.Replace( "monster_", '' );
                        monsterName = monsterName.Replace( '_', ' ' );
                        monsterName = string( monsterName[0] ).ToUppercase() + monsterName.SubString( 1 );
                    }

                    displayData.opAddAssign( monsterName );
                }

                if( isPlayer || canSeeMonster )
                {
                    displayData.opAddAssign( '\nHealth: ' );

                    displayData.opAddAssign( Math.max( 0, int(monster.pev.health) ) );
                    displayData.opAddAssign( '/' );
                    displayData.opAddAssign( int(monster.pev.max_health) );

                    if( isPlayer )
                    {
                        displayData.opAddAssign( '\nArmor: ' );
                        displayData.opAddAssign( int(monster.pev.armorvalue) );
                        displayData.opAddAssign( '/' );
                        displayData.opAddAssign( int(monster.pev.armortype) );

                        g_DisplayDataParams.r1 = g_DisplayDataParams.b1 = 0;
                        g_DisplayDataParams.g1 = 255;
                    }
                    else if( monster.IRelationship( player ) == R_AL )
                    {
                        g_DisplayDataParams.r1 = 0;
                        g_DisplayDataParams.g1 = g_DisplayDataParams.b1 = 255;
                    }
                    else
                    {
                        g_DisplayDataParams.g1 = g_DisplayDataParams.b1 = 0;
                        g_DisplayDataParams.r1 = 255;
                    }
                    g_PlayerFuncs.HudMessage( player, g_DisplayDataParams, displayData );
                }
            }
        }

        if( gpMap == MAP::TEST_CHAMBER )
        {
            TraceResult tr;
            Math.MakeVectors( player.pev.v_angle );
            g_Utility.TraceLine( player.EyePosition(), player.EyePosition() + player.GetAutoaimVector( 1.0 ) * 500.0f, dont_ignore_monsters, player.edict(), tr );

            if( g_EntityFuncs.IsValidEntity( tr.pHit ) )
            {
                CBaseEntity@ hit = g_EntityFuncs.Instance( tr.pHit );

                if( hit !is null )
                {
                    auto ckv = hit.GetCustomKeyvalues();

                    if( ckv.HasKeyvalue( "$s_message" ) )
                    {
                        g_PlayerFuncs.ClientPrint( player, HUD_PRINTCENTER, ckv.GetKeyvalue( "$s_message" ).GetString() + "\n" );
                    }
                }
            }

            if( ( player.pev.button & IN_SCORE ) != 0 && player.IsAlive() && ( player.m_afButtonLast & IN_SCORE ) != 0 )
            {
                test_chamber::g_Sections.Open( player );
            }
        }

        if( character is null )
        {
            auto observer = player.GetObserver();

            if( !observer.IsObserver() )
            {
                observer.StartObserver( player.pev.origin, player.pev.angles, false );
            }

            // Let late joined players join a role
            if( float( data[ "pm_selectcd" ] ) <= g_Engine.time )
            {
                data[ "pm_selectcd" ] = g_Engine.time + 1.0f;
                g_ClassSelectionMenu.Open( player );
            }

            player.pev.nextthink = g_Engine.time + 0.1f;
            return HOOK_CONTINUE;
        }

        if( !player.IsAlive() )
            return HOOK_CONTINUE;

        if( !data.exists( "pm_equiped" ) )
        {
            player.RemoveAllItems( false, false );
            ASEquipmentCharacter@ equipmentCharacter = gpEquipment.Characters[ character.Classify ];
            equipmentCharacter.Equip( player );
            data[ "pm_equiped" ] = true;
        }

        player.m_iHideHUD |= HIDEHUD_FLASHLIGHT;

        player.pev.armorvalue = Math.min( player.pev.armortype, player.pev.armorvalue );
        player.pev.health = Math.min( player.pev.health, player.pev.max_health );

        // Change impulse 101 command with our own weapons
        if( player.pev.impulse == 101 && g_PlayerFuncs.AdminLevel( player ) >= ADMIN_YES )
        {
            EquipAllWeapons( player );
            player.pev.impulse = 0;
        }

        // Don't allow flashlight while busy
        if( player.pev.impulse == 100 )
        {
            if( player.m_flNextAttack <= 0 )
                player.m_flNextAttack = 0.5f;
            else
                player.pev.impulse = 0;
        }

        if( gpItemsConfig.item_tracking )
            item_tracker::Think( player );

        if( gpCharactersConfig.ForcePlayerModels )
            player.SetOverriddenPlayerModel(character.Name);
        else
            player.ResetOverriddenPlayerModel( true, false );

        CBasePlayerWeapon@ lastWeapon = cast<CBasePlayerWeapon@>( data[ "current_weapon" ] );

        if( player.m_hActiveItem.IsValid() )
        {
            gpWeaponMedkitConfig.MedkitAmmoCap(player, data);

            auto weapon = cast<CBasePlayerWeapon@>( player.m_hActiveItem.GetEntity() );

            if( lastWeapon !is null && weapon !is lastWeapon )
            {
                ASWeaponConfig@ lastWeaponConfig = g_WeaponsConfig.GetContext( lastWeapon.GetClassname() );

                if( lastWeaponConfig !is null )
                {
                    lastWeaponConfig.WeaponHolster( player, lastWeapon, character );
                }
            }

            const string classname = ( weapon is null ? String::EMPTY_STRING : weapon.GetClassname() );

            @data[ "current_weapon" ] = weapon;

            if( weapon !is null )
            {
                ASWeaponConfig@ weaponConfig = g_WeaponsConfig.GetContext( classname );

                // We assume weaponConfig is not null.
                // If it is null then is a third party weapon.
                // the map is not designed to have other weapons than ours.
                // I don't have time to redesign this nor i care.
                if( weaponConfig is null )
                {
                    player.RemovePlayerItem( weapon );
                }
                else
                {
                    // Call deploy for vanilla weapons to update their models
                    if( !weaponConfig.IsCustomWeapon() && lastWeapon !is weapon )
                    {
                        weaponConfig.WeaponDeploy( player, weapon, character );
                    }

                    // Can we attack?
                    if( player.m_flNextAttack <= 0 )
                    {
                        if( ( player.pev.button & IN_ATTACK ) != 0 )
                        {
                            if( weapon.m_flNextPrimaryAttack < g_Engine.time )
                                weaponConfig.WeaponPrimaryAttack( player, weapon, character );
                        }

                        if( ( player.pev.button & IN_ATTACK2 ) != 0 )
                        {
                            if( weapon.m_flNextSecondaryAttack < g_Engine.time )
                                weaponConfig.WeaponSecondaryAttack( player, weapon, character );
                        }

                        if( ( player.pev.button & IN_ALT1 ) != 0 )
                        {
                            if( weapon.m_flNextTertiaryAttack < g_Engine.time )
                                weaponConfig.WeaponTertiaryAttack( player, weapon, character );
                        }
                    }

                    weaponConfig.PlayerThink( player, weapon, character );

                    if( player.pev.impulse == 100 )
                    {
                        if( Flashlight::IsValidWeapon( player, weapon, weaponConfig ) )
                        {
                            player.pev.impulse = 0;

                            ASWeaponLightConfig@ weaponFlashlightConfig = cast<ASWeaponLightConfig@>( weaponConfig );

                            if( weaponFlashlightConfig !is null )
                            {
                                weaponFlashlightConfig.FlashlightToggle( player, weapon );
                            }
                        }
                        else if( character.IsHEV && player.pev.armorvalue > 0 )
                        {
                            // Dummy. night vision code all bellow.
                        }
                        else
                        {
                            player.pev.impulse = 0;

                            CBasePlayerWeapon@ flashlightWeapon = null;

                            for( uint ui = 0; ui < MAX_ITEM_TYPES; ui++ )
                            {
                                CBasePlayerItem@ item = player.m_rgpPlayerItems(ui);

                                while( item !is null )
                                {
                                    @flashlightWeapon = cast<CBasePlayerWeapon@>(item);
                                    ASWeaponLightConfig@ weaponFlashlightConfig = null;

                                    if( flashlightWeapon !is null )
                                        @weaponFlashlightConfig = cast<ASWeaponLightConfig@>( g_WeaponsConfig.Interfaces[ flashlightWeapon.GetClassname() ] );

                                    if( weaponFlashlightConfig !is null && Flashlight::IsValidWeapon( player, flashlightWeapon, weaponFlashlightConfig ) )
                                    {
                                        weaponFlashlightConfig.FlashlightToggle( player, flashlightWeapon, true );

                                        ui = MAX_ITEM_TYPES; // Break for loop
                                        break;
                                    }

                                    @flashlightWeapon = null;
                                    @item = cast<CBasePlayerWeapon@>( item.m_hNextItem.GetEntity() );
                                }
                            }

                            if( flashlightWeapon is null )
                            {
                                if( player.HasNamedPlayerItem( "weapon_bts_chemlight" ) !is null )
                                {
                                    player.SelectItem( "weapon_bts_chemlight" );
                                }
                                else if( player.HasNamedPlayerItem( "weapon_bts_flaregun" ) !is null )
                                {
                                    player.SelectItem( "weapon_bts_flaregun" );
                                }
                                else if( player.HasNamedPlayerItem( "weapon_bts_flare" ) !is null )
                                {
                                    player.SelectItem( "weapon_bts_flare" );
                                }
                                else
                                {
                                    g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "bts_rc/items/flashlight1.wav", 0.8f, ATTN_NORM, 0, PITCH_NORM );
                                }
                            }
                        }
                    }
                }
            }
        }
        else if( lastWeapon !is null )
        {
            ASWeaponConfig@ lastWeaponConfig = cast<ASWeaponConfig@>( g_WeaponsConfig.Interfaces[ lastWeapon.GetClassname() ] );

            if( lastWeaponConfig !is null )
            {
                lastWeaponConfig.WeaponHolster( player, lastWeapon, character );
                @data[ "current_weapon" ] = null;
            }
        }

        if( character.IsHEV )
        {
            int state = int( data["helmet_nv_state"] );

            // Not enough power, Shut down
            if( player.pev.armorvalue <= 0 )
            {
                if( state == 1 )
                {
                    g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "bts_rc/items/nvg_off.wav", 1.0, ATTN_NORM, 0, PITCH_NORM );

                    Player::ScreenFade::Create()
                        .SetPlayer( player )
                        .SetColor( 250, 200, 20, 255 )
                        .SetDuration( 1.0f, 0.5f )
                        .SetFlag( FFADE::FFADE_MODULATE )
                        .SetPriority(6)
                    .Send();
                }
                else if( player.pev.impulse == 100 )
                {
                    g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "items/suitchargeno1.wav", 1.0, ATTN_NORM, 0, PITCH_NORM );
                }

                data["helmet_nv_state"] = state = 0;
            }
            // Catch impulse command and toggle night vision state
            else if( player.pev.impulse == 100 )
            {
                data["helmet_nv_state"] = ( state == 1 ? 0 : 1 );

                if( state == 1 )
                    data["helmet_nv_startup"] = 0;

                auto fade = Player::ScreenFade::Create()
                    .SetPlayer( player )
                    .SetColor( 250, 200, 20, 255 )
                    .SetDuration( 1.0f, 0.5f )
                    .SetFlag( FFADE::FFADE_MODULATE )
                    .SetPriority(6);

                if( state == 0 )
                {
                    fade.SetPriority(5)
                        .SetFlag( FFADE::FFADE_STAYOUT )
                        .SetFlag( FFADE::FFADE_INMUTABLE );
                }

                fade.Send();

                g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, ( state == 1 ? "bts_rc/items/nvg_off.wav" : "bts_rc/items/nvg_on.wav" ), 1.0, ATTN_NORM, 0, PITCH_NORM );
            }

            // Night vision ON, drain and light.
            if( state == 1 )
            {
                // Show even when dead lying.
                if( !player.GetObserver().IsObserver() )
                {
                    if( float( data["helmet_nv_drain"] ) <= g_Engine.time )
                    {
                        player.pev.armorvalue--;
                        data["helmet_nv_drain"] = 12 + g_Engine.time;
                    }

                    int nv_radius = int( data["helmet_nv_startup"] );

                    if( nv_radius <= 40 )
                    {
                        nv_radius++;
                        data["helmet_nv_startup"] = nv_radius;
                    }

                    float lightDuration = Player::ClientPrediction( player, 0.2f );

                    NetworkMessage m( MSG_ONE, NetworkMessages::SVC_TEMPENTITY, player.edict() );
                        m.WriteByte( TE_DLIGHT );
                        m.WriteCoord( player.pev.origin.x );
                        m.WriteCoord( player.pev.origin.y );
                        m.WriteCoord( player.pev.origin.z );
                        m.WriteByte( nv_radius );
                        m.WriteByte( 255 );
                        m.WriteByte( 255 );
                        m.WriteByte( 255 );
                        m.WriteByte( Math.min( 255, int( Math.Ceil( lightDuration * 10.0f ) ) ) );
                        m.WriteByte( 1 );
                    m.End();
                }
                else
                {
                    Player::ScreenFade::Create()
                        .SetPlayer( player )
                        .SetColor( RGBA_BLACK )
                        .SetDuration( 0.0f, 0.0f )
                        .SetFlag( FFADE::FFADE_STAYOUT )
                        .SetFlag( FFADE::FFADE_OUT )
                        .SetPriority(1)
                    .Send();

                    data["helmet_nv_state"] = 0;
                }
            }
        }

        if( player.pev.impulse == 100 )
            player.pev.impulse = 0;

        return HOOK_CONTINUE;
    }
}
