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

// Implementation of HL2-like pickup of objects to toss/throw them.
interface IPickable
{
    // Called when the player is looking at an entity and presses the use key.
    // Return true if the given entity can be picked up by this implementation.
    bool PickableIsValid( CBasePlayer@ player, CBaseEntity@ pickable );
    // Called when the player drop/throw this item.
    void PickableDrop( CBasePlayer@ player, Entity@ pickable );
    // Called when the item is pick up.
    void PickablePickup( CBasePlayer@ player, CBaseEntity@ pickable );
    // Called on player think while holding a item. can update angles or do special handling after the set origin.
    void PickableHold( CBasePlayer@ player, Entity@ pickable );
    // Whatever player can throw the item with primary attack.
    bool PickableCanThrow( CBasePlayer@ player, Entity@ pickable );
    // Force at whim the pickable is thrown. you can pre-set gravity and friction here.
    float PickableThrowForce( CBasePlayer@ player, Entity@ pickable );
}

namespace Pickable
{
    final class ASPickableObjects : IPickable
    {
        bool PickableIsValid( CBasePlayer@ player, CBaseEntity@ pickable ) override
        {
            string classname = pickable.GetClassname();

            if( classname == "grenade" )
            {
                return ( string( pickable.pev.model ) == gpWeaponHandGrenadeConfig.world_model );
            }

            return false;
        }

        void PickableDrop( CBasePlayer@ player, Entity@ pickable ) override
        {
        }

        void PickablePickup( CBasePlayer@ player, CBaseEntity@ pickable ) override
        {
            string classname = pickable.GetClassname();

            if( classname == "grenade" )
            {
                @pickable.pev.owner = player.edict();
            }
        }

        void PickableHold( CBasePlayer@ player, Entity@ pickable ) override
        {
            if( pickable.Valid )
            {
                string classname = pickable.toEntity.GetClassname();

                if( classname == "grenade" )
                {
                    pickable.toEntvars.angles.x = 0;
                    pickable.toEntvars.angles.y = 0;
                    pickable.toEntvars.angles.z = 90;
                }
            }
        }

        bool PickableCanThrow( CBasePlayer@ player, Entity@ pickable ) override
        {
            return true;
        }

        float PickableThrowForce( CBasePlayer@ player, Entity@ pickable ) override
        {
            return 300;
        }
    }

    array<IPickable@> __gpPickableInterfaces__;

    // Return whatever the given entity is being held pickup.
    bool IsBeingHeld( CBaseEntity@ pickup )
    {
        return ( pickup.GetUserData().exists( "pickable_owner" ) );
    }

    // Return whatever the given entity is being held pickup by the given player.
    bool IsBeingHeld( CBasePlayer@ player, CBaseEntity@ pickup )
    {
        Entity@ handle;
        dictionary@ data = pickup.GetUserData();
        return ( data.get( "pickable_owner", @handle ) && handle !is null && handle.Valid && handle.toEntity !is null && player is handle.toEntity );
    }

    void __PickableRelease__( CBasePlayer@ player, IPickable@ ctx, Entity@ pickable )
    {
        if( pickable !is null && pickable.Valid )
        {
            CBaseEntity@ pickup = pickable.toEntity;

            dictionary@ pickupData = pickup.GetUserData();

            pickup.pev.movetype = int( pickupData[ "pickable_movetype" ] );
            pickup.pev.solid = int( pickupData[ "pickable_solid" ] );

            pickupData.delete( "pickable_owner" );
            pickupData.delete( "pickable_movetype" );
            pickupData.delete( "pickable_solid" );

            ctx.PickableDrop( player, pickable );

            pickable.Clear();
        }

        if( player !is null )
        {
            player.UnblockWeapons( player );
            dictionary@ data = player.GetUserData();
            data.delete( "pickable_entity" );
            data.delete( "pickable_context" );
            data[ "pickable_cooldown" ] = g_Engine.time + 0.5f;
        }
    }

    // Return the buttons pressed this frame, combining the engine edge state with our own.
    int __PressedButtons__( CBasePlayer@ player, dictionary@ data )
    {
        const int buttons = player.pev.button;

        // Default to the current state so a key that is already held when this
        // player data is first created is not misinterpreted as a fresh press.
        int lastButtons = buttons;
        data.get( "pickable_last_buttons", lastButtons );

        const int pressed = ( buttons & ~lastButtons ) | player.m_afButtonPressed;

        data[ "pickable_last_buttons" ] = buttons;

        return pressed;
    }

    void __HandlePickups__( CBasePlayer@ player, dictionary@ data )
    {
        if( player is null || data is null )
            return;

        const int pressedButtons = __PressedButtons__( player, data );

        IPickable@ ctx;

        // Already holding something.
        if( data.get( "pickable_context", @ctx ) && ctx !is null )
        {
            Entity@ handle;

            if( !data.get( "pickable_entity", @handle ) || handle is null || !handle.Valid || handle.toEntity is null )
            {
                data.delete( "pickable_entity" );
                data.delete( "pickable_context" );
                player.UnblockWeapons( player );
                data[ "pickable_cooldown" ] = g_Engine.time + 0.5f;
                return;
            }

            if( !player.IsAlive() || !player.IsConnected() )
            {
                __PickableRelease__( player, ctx, handle );
                return;
            }

            // Drop on a fresh use press.
            if( ( pressedButtons & IN_USE ) != 0 )
            {
                __PickableRelease__( player, ctx, handle );
                return;
            }

            // Throw on a fresh attack press.
            if( ( pressedButtons & IN_ATTACK ) != 0 && ctx.PickableCanThrow( player, handle ) )
            {
                Math.MakeVectors( player.pev.v_angle );
                handle.toEntvars.velocity = g_Engine.v_forward * ctx.PickableThrowForce( player, handle ) + player.pev.velocity;

                __PickableRelease__( player, ctx, handle );
                return;
            }

            Math.MakeVectors( player.pev.v_angle );

            const Vector eye = player.EyePosition();
            Vector holdOrigin = eye + g_Engine.v_forward * 48;

            TraceResult tr;
            g_Utility.TraceLine( eye, holdOrigin, IGNORE_MONSTERS::dont_ignore_monsters, IGNORE_GLASS::dont_ignore_glass, player.edict(), tr );

            // Keep the entity in front of the player's eyes without pushing it inside a wall.
            if( tr.flFraction < 1.0f )
            {
                // Extra distance kept between the held item and a wall. -TODO Maybe use bbox size?
                float distance = ( tr.vecEndPos - eye ).Length() - 8.0f;
                holdOrigin = eye + g_Engine.v_forward * Math.max( 0.0f, distance );
            }

            g_EntityFuncs.SetOrigin( handle.toEntity, holdOrigin );

            ctx.PickableHold( player, handle );

            return;
        }

        // Only try to pick something up on a fresh use key press.
        if( !player.IsAlive() || !player.IsConnected() || ( pressedButtons & IN_USE ) == 0 )
            return;

        // Cooldown only matters after an actual pickup attempt.
        float time;
        data.get( "pickable_cooldown", time );

        if( time > g_Engine.time )
            return;

        Math.MakeVectors( player.pev.v_angle );

        const Vector eye = player.EyePosition();

        TraceResult tr;
        g_Utility.TraceLine( eye, eye + g_Engine.v_forward * 48, IGNORE_MONSTERS::dont_ignore_monsters, IGNORE_GLASS::dont_ignore_glass, player.edict(), tr );

        CBaseEntity@ pickup = null;
        IPickable@ pickupCtx = null;

        CBaseEntity@ candidate = null;

        while( ( @candidate = g_EntityFuncs.FindEntityInSphere( candidate, tr.vecEndPos, 64, "*", "classname" ) ) !is null )
        {
            if( candidate.GetUserData().exists( "pickable_owner" ) )
                continue;

            for( uint ui = 0; ui < __gpPickableInterfaces__.length(); ui++ )
            {
                IPickable@ candidateCtx = __gpPickableInterfaces__[ui];

                if( candidateCtx is null )
                    continue;

                if( !candidateCtx.PickableIsValid( player, candidate ) )
                    continue;

                @pickup = candidate;
                @pickupCtx = candidateCtx;
            }
        }

        if( pickup is null || pickupCtx is null )
        {
            data[ "pickable_cooldown" ] = g_Engine.time + 0.5f;
            return;
        }

        Entity@ entity = Entity( pickup );
        Entity@ ownerHandle = Entity( player );

        dictionary@ pickupData = pickup.GetUserData();
        pickupData[ "pickable_movetype" ] = pickup.pev.movetype;
        pickupData[ "pickable_solid" ] = pickup.pev.solid;
        @pickupData[ "pickable_owner" ] = ownerHandle;

        pickup.pev.movetype = MOVETYPE::MOVETYPE_NONE;
        pickup.pev.solid = SOLID_NOT;
        pickup.pev.velocity = g_vecZero;

        @data[ "pickable_entity" ] = entity;
        @data[ "pickable_context" ] = pickupCtx;

        player.BlockWeapons( player );

        pickupCtx.PickablePickup( player, pickup );
    }
}
