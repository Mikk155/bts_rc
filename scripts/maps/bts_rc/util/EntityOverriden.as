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

namespace EntityOverriden
{
    array<EntityOverriden@> gpEntityOverriden(0);

    weakref<Logger> g_Logger = Logger::Shared( "EntityOverriden" );

    // Register the given EntityOverriden
    void Register( EntityOverriden@ instance )
    {
        if( instance.m_Logger.get() !is null && instance.m_Logger.get().info.active )
            instance.m_Logger.get().info( "Registering EntityOverriden" );

        gpEntityOverriden.insertLast(instance);
    }

    // Register a entity to its EntityOverriden system
    bool Register( CBaseEntity@ entity, CBaseMonster@ monster )
    {
        bool added = false;

        uint length = gpEntityOverriden.length();

        for( uint ui = 0; ui < length; ui++ )
        {
            EntityOverriden@ overrider = gpEntityOverriden[ui];

            if( overrider !is null && overrider.AddEntity( entity, monster ) )
            {
                if( overrider.m_Logger.get() !is null && overrider.m_Logger.get().debug.active )
                    overrider.m_Logger.get().debug( "Registering {} at {}", { entity.GetClassname(), String::from_Vector( entity.pev.origin, ' ', true ) } );
                added = true;
            }
        }
        return added;
    }

    dictionary locked;

    bool lock( CBaseEntity@ entity, const string&in fnName )
    {
        EHandle handle;

        if( locked.get( fnName, handle ) && handle.IsValid() && handle.GetEntity() !is null && handle.GetEntity() is entity )
        {
            if( g_Logger.get() !is null && g_Logger.get().warning.active )
            {
                dictionary@ kwargs = { { "fnName", fnName } };
                g_Logger.get().warning( "\"{fnName}\" locked! your EntityOverriden::{fnName} is in loop and the sub calls will be ignored. if re-call is intended first clean up by: EntityOverriden::lock.delete( {fnName} );", null, kwargs );
            }
            return false;
        }

        locked[ fnName ] = EHandle( entity );
        return true;
    }

    void CallDealsDamage( DamageInfo@ info )
    {
        if( lock( info.pVictim, "DealsDamage" ) )
        {
            CBaseEntity@ overriden = ( info.pAttacker !is null ? info.pAttacker : ( info.pInflictor !is null ? info.pInflictor : null ) );

            if( overriden !is null )
            {
                uint length = EntityOverriden::gpEntityOverriden.length();

                for( uint ui = 0; ui < length; ui++ )
                {
                    EntityOverriden@ overrider = EntityOverriden::gpEntityOverriden[ui];

                    int index;

                    if( overrider !is null && overrider.Find( overriden, index, void ) )
                    {
                        if( overrider.CheckFlags( overrider.DealsDamage( index, cast<CBaseMonster@>( overriden ), info ), index ) )
                            break;
                    }
                }
            }
            locked.delete( "DealsDamage" );
        }
    }
}

enum EntityOverridenAction
{
    None = 0,
    Remove = ( 1 << 0 ),
    Break = ( 1 << 1 )
};

/// Inherit from this class to make changes into map entities
abstract class EntityOverriden
{
    // https://github.com/anjo76/angelscript/issues/68
    const string& GetName() const
    {
        if( g_Logger.get() !is null && g_Logger.get().critical.active )
            g_Logger.get().critical( "Unnamed EntityOverriden instance! Make sure to override the GetName method." );
        m_Handles[ m_Handles.length() ]; // Stop the module somehow since no "throw" exists x[
        return String::EMPTY_STRING;
    }

    weakref<Logger> m_Logger = Logger::Shared( this.GetName() );

    // List of entities
    protected array<EHandle> m_Handles(0);

    // Find a entity by reference. return it's index and handle in m_Handles.
    bool Find( CBaseEntity@ entity, int &out index, EHandle &out handle )
    {
        if( entity !is null )
        {
            uint length = this.m_Handles.length();

            CBaseEntity@ e = null;

            for( uint ui = 0; ui < length; ui++ )
            {
                EHandle h = this.m_Handles[ui];

                if( h.IsValid() && ( @e = h.GetEntity() ) !is null && e is entity )
                {
                    index = ui;
                    handle = h;
                    return true;
                }
            }
        }
        return false;
    }

    // Find a entity by reference. return it's handle in m_Handles.
    bool Find( CBaseEntity@ entity, EHandle &out handle )
    {
        return this.Find( entity, void, handle );
    }

    // Find a entity by reference. return it's index in m_Handles.
    bool Find( CBaseEntity@ entity, int &out index )
    {
        return this.Find( entity, index, void );
    }

    // Removes the entity with the given index at m_Handles.
    void Remove( int index )
    {
        if( index >= 0 && index < int( this.m_Handles.length() ) )
        {
            if( m_Logger.get() !is null && m_Logger.get().debug.active )
                m_Logger.get().debug( "Removing entity at index {}", { index } );

            this.m_Handles.removeAt( index );
        }
    }

    // Get the entity at the given index at m_Handles. null if out of range.
    CBaseEntity@ Get( int index )
    {
        if( index >= 0 && index < int( this.m_Handles.length() ) )
        {
            return this.m_Handles[index].GetEntity();
        }
        return null;
    }

    CBaseEntity@ opIndex( int index )
    {
        return this.Get(index);
    }

    // Find a entity by reference. if exists in m_Handles removes it.
    void Remove( CBaseEntity@ entity )
    {
        int index;

        if( this.Find( entity, index, void ) )
        {
            this.Remove( index );
        }
    }

    // Whatever a entity should be added to the instance, entity and monster are the same instance just casted before hand.
    bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster )
    {
        this.m_Handles.insertLast( EHandle( entity ) );
        return true;
    }

    // Called every frame for every entity in this.m_Handles. See EntityOverridenAction for bits
    uint EntityThink( uint index, CBaseEntity@ entity, CBaseMonster@ monster )
    {
        return EntityOverridenAction::None;
    }

    // Called every time a entity in this.m_Handles takes damage. See EntityOverridenAction for bits
    uint TakeDamage( uint index, CBaseMonster@ monster, DamageInfo@ info )
    {
        return EntityOverridenAction::None;
    }

    // Called every time a entity in this.m_Handles deals damage to players or monsters. See EntityOverridenAction for bits
    uint DealsDamage( uint index, CBaseMonster@ monster, DamageInfo@ info )
    {
        return EntityOverridenAction::None;
    }

    // Called every time a entity in this.m_Handles is killed. See EntityOverridenAction for bits
    uint Killed( uint index, CBaseMonster@ monster, CBaseEntity@ attacker, bool gibbed )
    {
        return EntityOverridenAction::None;
    }

    // Whatever it's a think instance and it's time to call Think
    bool ShouldThink()
    {
        return ( this.thinks && g_Engine.time >= this.nextthink );
    }

    bool CheckFlags( uint flags, int index ) final
    {
        if( ( flags & EntityOverridenAction::Remove ) != 0 )
        {
            if( m_Logger.get() !is null && m_Logger.get().debug.active )
                m_Logger.get().debug( "requested to remove a entity at index {}", { index } );

            this.Remove( index );
        }

        if( ( flags & EntityOverridenAction::Break ) != 0 )
        {
            return true;
        }

        return false;
    }

    // Called every frame before EntityThink.
    void Think()
    {
        this.nextthink = g_Engine.time + this.interval;

        uint length = this.m_Handles.length();

        for( int index = length; index-- > 0; )
        {
            EHandle handle = this.m_Handles[index];

            CBaseEntity@ entity = null;

            if( !handle.IsValid() || ( @entity = handle.GetEntity() ) is null )
            {
                if( m_Logger.get() !is null && m_Logger.get().debug.active )
                    m_Logger.get().debug( "Got an invalid handle at index {}", { index } );
                this.Remove( index );
                continue;
            }

            CBaseMonster@ monster = null;

            if( entity.IsMonster() )
                @monster = cast<CBaseMonster@>(entity);

            if( this.CheckFlags( EntityThink( index, entity, monster ), index ) )
                break;
        }
    }

    protected bool thinks = false;
    protected float interval;
    protected float nextthink;

    // Set entity think rate, Use a negative value to stop thinking.
    void SetThink( float time ) final
    {
        this.interval = time;
        this.thinks = ( this.interval >= 0.0 );

        if( this.thinks )
        {
            if( m_Logger.get() !is null && m_Logger.get().debug.active )
                m_Logger.get().debug( "Set think to {}", { this.interval } );

            this.nextthink = g_Engine.time + this.interval;
        }
        else
        {
            if( m_Logger.get() !is null && m_Logger.get().debug.active )
                m_Logger.get().debug( "Stop thinking" );
        }
    }
}
