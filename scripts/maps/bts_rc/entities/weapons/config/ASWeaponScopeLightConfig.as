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

bool ASWeaponScopeLightConfigSchema = g_MapConfig.RegisterSchemaDefinition( "ASWeaponScopeLightConfig", // disable-line W117
"""{
    "scope_fov":
    {
        "description": "FOV when using scope",
        "type": "integer",
        "minimum": 10,
        "maximum": 70
    },
    "scope_color":
    {
        "description": "Night vision color when using scope",
        "type": "array",
        "items": { "type": "integer", "minimum": 0, "maximum": 255 },
        "minItems": 3,
        "maxItems": 3
    }
}""" );

// ASWeaponConfig::WeaponHolster is too late!! Call DisableZoom yourself in your weapon.
abstract class ASWeaponScopeLightConfig : ASWeaponConfig
{
    private int m_FOV;
    private int[] m_Color;

    // view model used when scope is active
    const string& get_zoom_view_model()
    {
        return this.view_model;
    }

    const string& get_zoom_animation_extension()
    {
        return this.animation_extension;
    }

    const uint8 get_animation_zoom()
    {
        return this.animation_draw;
    }

    void ToggleZoom( CBasePlayer@ player, CBasePlayerWeapon@ weapon )
    {
        g_SoundSystem.EmitSoundDyn( player.edict(), SOUND_CHANNEL::CHAN_WEAPON, "weapons/sniper_zoom.wav", 1.0f, ATTN_NORM, 0, PITCH_NORM );

        if( player.m_iFOV == 0 )
        {
            weapon.pev.fuser1 = g_Engine.time + this.secondary_cooldown;
            weapon.SendWeaponAnim( this.animation_zoom + ( weapon.m_iClip == 0 ? 1 : 0 ), 0, weapon.pev.body );
            Player::ScreenFade::Create()
                .SetPlayer( player )
                .SetColor( RGBA_BLACK )
                .SetDuration( this.secondary_cooldown, 0.5f )
                .SetFlag( FFADE::FFADE_OUT )
                .SetPriority(3)
            .Send();
        }
        else
        {
            player.m_iFOV = 0;
            player.m_szAnimExtension = this.animation_extension;
            player.pev.viewmodel = this.view_model;
            weapon.SendWeaponAnim( this.animation_zoom + ( weapon.m_iClip == 0 ? 3 : 2 ), 0, weapon.pev.body );
            Player::ScreenFade::Create()
                .SetPlayer( player )
                .SetColor( RGBA_BLACK )
                .SetDuration( 0.5f, 0.3 )
                .SetFlag( FFADE::FFADE_IN )
                .SetPriority(3)
            .Send();
        }
    }

    // Disable zoom. returns whatever it was active
    bool DisableZoom( CBasePlayer@ player, CBasePlayerWeapon@ weapon )
    {
        if( player.m_iFOV != 0 )
        {
            this.ToggleZoom( player, weapon );
            return true;
        }
        return false;
    }

    void WeaponSecondaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        this.ToggleZoom( player, weapon );
        weapons::SetCooldown( weapon, player, this.GetCooldown( util::IsTrainedPersonal( player ), AttackType::Secondary ) + 0.3f );
        ASWeaponConfig::WeaponSecondaryAttack( player, weapon, character );
    }

    void PlayerThink( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
    {
        ASWeaponConfig::PlayerThink( player, weapon, character );

        if( weapon.pev.fuser1 > 0 )
        {
            if( weapon.pev.fuser1 <= g_Engine.time )
            {
                player.m_iFOV = this.m_FOV;
                player.m_szAnimExtension = this.zoom_animation_extension;
                player.pev.viewmodel = this.zoom_view_model;
                weapon.pev.fuser1 = 0;
            }
            return;
        }

        if( player.m_iFOV == 0 )
            return;

        Vector vecSrc = player.GetGunPosition();

        Math.MakeVectors( player.pev.v_angle + player.pev.punchangle );

        TraceResult tr;

        edict_t@ edict = player.edict();

        Vector vecEnd = vecSrc + g_Engine.v_forward * 2048;
        g_Utility.TraceLine(
            vecSrc,
            vecEnd,
            IGNORE_MONSTERS::dont_ignore_monsters,
            IGNORE_GLASS::ignore_glass,
            edict,
            tr
        );

        Player::ScreenFade::Create()
            .SetPlayer( player )
            .SetColor( this.m_Color[0], this.m_Color[1], this.m_Color[2], 255 )
            .SetDuration( 0.5f, 0.3 + Player::ClientPrediction( player, 0.1f ) )
            .SetFlag( FFADE::FFADE_MODULATE )
            .SetPriority(3)
        .Send();

        float lightDuration = Player::ClientPrediction( player, 0.2f );

        {
            NetworkMessage m( MSG_ONE, NetworkMessages::SVC_TEMPENTITY, edict );
                m.WriteByte( TE_DLIGHT );
                m.WriteCoord( tr.vecEndPos.x );
                m.WriteCoord( tr.vecEndPos.y );
                m.WriteCoord( tr.vecEndPos.z );
                m.WriteByte( 128 );   // radius
                m.WriteByte( 255 );
                m.WriteByte( 255 );
                m.WriteByte( 255 );
                m.WriteByte( Math.min( 255, int( Math.Ceil( lightDuration * 10.0f ) ) ) );
                m.WriteByte( 1 );
            m.End();
        }

        {
            NetworkMessage m( MSG_ONE, NetworkMessages::SVC_TEMPENTITY, edict );
                m.WriteByte( TE_DLIGHT );
                m.WriteCoord( player.pev.origin.x );
                m.WriteCoord( player.pev.origin.y );
                m.WriteCoord( player.pev.origin.z );
                m.WriteByte( 16 );   // radius
                m.WriteByte( 255 );
                m.WriteByte( 255 );
                m.WriteByte( 255 );
                m.WriteByte( Math.min( 255, int( Math.Ceil( lightDuration * 10.0f ) ) ) );
                m.WriteByte( 1 );
            m.End();
        }
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Weapon config",
            "description": "weapon-related gameplay modifiers.",
            "allOf":
            [
                "ASWeaponConfig",
                "ASWeaponScopeLightConfig"
            ],
            "properties":
            {
            }
        }""";
    }

    void Precache() override
    {
        g_Game.PrecacheModel( this.zoom_view_model );
        g_SoundSystem.PrecacheSound( "weapons/sniper_zoom.wav" );
        ASWeaponConfig::Precache();
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.m_FOV = int( config[ "scope_fov" ] );

        meta_api::json::v2::json@ nightvision = config[ "scope_color" ];
        m_Color = { int( nightvision[0] ), int( nightvision[1] ), int( nightvision[2] ) };

        return ASWeaponConfig::Register( config );
    }
}
