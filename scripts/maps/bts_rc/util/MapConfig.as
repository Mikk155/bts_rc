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

void RegisterContexts()
{
    if( g_Logger.get() !is null && g_Logger.get().debug.active )
        g_Logger.get().debug( "Registering map configuration contexts." );

    // Items
    g_MapConfig.Register( gpItemsConfig ); // Always active

    // Weapons
    g_MapConfig.Register( gpWeaponCrowbarConfig ); // Always active
    g_MapConfig.Register( gpWeaponScrewDriverConfig ); // Always active
    g_MapConfig.Register( gpWeaponPoolstickConfig ); // Always active
    g_MapConfig.Register( gpWeaponPipeWrenchConfig ); // Always active
    g_MapConfig.Register( gpWeaponPipeConfig ); // Always active
    g_MapConfig.Register( gpWeaponKnifeConfig ); // Always active
    g_MapConfig.Register( gpWeaponAxeConfig ); // Always active
    g_MapConfig.Register( gpWeaponBroomConfig ); // Always active
    g_MapConfig.Register( gpWeaponSpannerConfig ); // Always active
    g_MapConfig.Register( gpWeaponBerettaConfig ); // Always active
    g_MapConfig.Register( gpWeaponEagleConfig ); // Always active
    g_MapConfig.Register( gpWeaponGlockConfig ); // Always active
    g_MapConfig.Register( gpWeaponGlock17fConfig ); // Always active
    g_MapConfig.Register( gpWeaponGlock18Config ); // Always active
    g_MapConfig.Register( gpWeaponGlockSDConfig ); // Always active
    g_MapConfig.Register( gpWeaponSW637Config ); // Always active
    g_MapConfig.Register( gpWeaponPythonConfig ); // Always active
    g_MapConfig.Register( gpWeaponMP5Config ); // Always active
    g_MapConfig.Register( gpWeaponMP5GLConfig ); // Always active
    g_MapConfig.Register( gpWeaponUziConfig ); // Always active
    g_MapConfig.Register( gpWeaponUziSDConfig ); // Always active
    g_MapConfig.Register( gpWeaponM4Config ); // Always active
    g_MapConfig.Register( gpWeaponM4SDConfig ); // Always active
    g_MapConfig.Register( gpWeaponM16Config ); // Always active
    g_MapConfig.Register( gpWeaponM16SDConfig ); // Always active
    g_MapConfig.Register( gpWeaponSniperRifleConfig ); // Always active
    g_MapConfig.Register( gpWeaponShotgunConfig ); // Always active
    g_MapConfig.Register( gpWeaponSBShotgunConfig ); // Always active
    g_MapConfig.Register( gpWeaponSawConfig ); // Always active
    g_MapConfig.Register( gpWeaponSawSDConfig ); // Always active
    g_MapConfig.Register( gpWeaponM79Config ); // Always active
    g_MapConfig.Register( gpWeaponXBowConfig ); // Always active
    g_MapConfig.Register( gpWeaponHandGrenadeConfig ); // Always active
    g_MapConfig.Register( gpWeaponFlamethrowerConfig ); // Always active
    g_MapConfig.Register( gpWeaponFlareConfig ); // Always active
    g_MapConfig.Register( gpWeaponFlareGunConfig ); // Always active
    g_MapConfig.Register( gpWeaponMedkitConfig ); // Always active
    g_MapConfig.Register( gpWeaponFlashlight ); // Always active
    g_MapConfig.Register( gpWeaponChemlightConfig ); // Always active
    g_MapConfig.Register( gpWeaponSledgeHammerConfig ); // Always active
    g_MapConfig.Register( gpWeaponProtoGaussConfig ); // Always active

    g_MapConfig.Register( g_WeaponsConfig ); // Always active

    g_MapConfig.Register( gpDynamicEquipment ); // Always active

    g_MapConfig.Register( gpEquipment ); // Always active

    // No ordering required:
    g_MapConfig.Register( ASBloodPuddleConfig() );
    g_MapConfig.Register( ASZombieUncrabConfig() );
    g_MapConfig.Register( ASDeathDropConfig() );
    g_MapConfig.Register( ASAimingLasersConfig() );
    g_MapConfig.Register( ASBlackOpsFlashbang() );
    g_MapConfig.Register( ASGruntEngineer() );
    g_MapConfig.Register( ASWallRechargerConfig() ); // Always active

    g_MapConfig.Register( ASRoboGrunt() ); // Always active
    g_MapConfig.Register( ASRoboGruntBoss() ); // Always active
    g_MapConfig.Register( ASZombieEngineer() ); // Always active
    g_MapConfig.Register( gpPanthereyeConfig ); // Always active
    g_MapConfig.Register( ASParasite() ); // Always active

    g_MapConfig.Register( g_MapConfig ); // Always active
    g_MapConfig.Register( g_DataTracker ); // Always active

    if( g_Logger.get() !is null && g_Logger.get().debug.active )
        g_Logger.get().debug( "Map configuration contexts registered." );
}

void RegisteredContext( IConfigurable@ ctx )
{
    // IPickable interface.
    {
        IPickable@ pickable = cast<IPickable@>( ctx );

        if( pickable !is null )
        {
            Pickable::__gpPickableInterfaces__.insertLast( pickable );
        }
    }
}

// Inherit from this interface to configure contexts from one key at the root json
// Register your contexts at ASMapConfig::Registry()
// Do NOT hold references to your object if Register can return false.
interface IConfigurable
{
    // Unique key name in the root json object
    const string& GetName() const;

    // Schema for validating your object. return null to avoid validation.
    // In this project the key "allOf" in your root object works differently than in regular schema validations,
    // It is an array of string containing key names defined in the schema's "$defs" which you can insert properties using ASMapConfig::RegisterSchemaDefinition
    // Whose values of the property in $defs will be added to your object's properties but not overriden so you can have custom default values, descriptions and the likes.
    const string GetSchema() const;

    // Called at MapInit with the json object at the root containing GetName() as key.
    // Return false to remove reference to the context.
    // In this method you can reference "this" to any variable handle.
    bool Register( meta_api::json::v2::json@ config );
}

final class ASMapConfig : IConfigurable
{
    weakref<Logger> m_Logger = Logger::Shared( "map_config" );

    const string& GetName() const override
    {
        return "map_config";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Map configuration",
            "description": "Configuration about the *configuration* system.",
            "properties":
            {
                "allow_reload":
                {
                    "type": "boolean",
                    "description": "When true the map scripts will keep json schemas in memory and register a command to reload json files run time. useful to test specific changes without restarting the whole map."
                },
                "skip_validation":
                {
                    "type": "boolean",
                    "description": "Set true to skip json schema validation and improve loading time. You MUST define everything from default config in here or exceptions WILL raise. You MUST NOT use wrong variables or exceptions WILL raise."
                }
            }
        }""";
    }

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.m_AllowReload = ( g_Debug || bool( config[ "allow_reload" ] ) );

        return true;
    }

    meta_api::json::v2::json@ m_json;
    meta_api::json::v2::json@ m_defaults;
    meta_api::json::v2::json@ m_GlobalSchema = meta_api::json::v2::json();
    meta_api::json::v2::json@ m_GlobalSchemaDefinitions = meta_api::json::v2::json();
    meta_api::json::v2::json@ m_GlobalSchemaProperties = meta_api::json::v2::json();

    private
        bool m_MapInit = true;

        // Return true if we're still at MapInit parsing the config for a first time
        const bool get_MapLoading() const
        {
            return m_MapInit;
        }

    private
        bool m_AllowReload = false;

    private
        bool m_SkipValidation = false;

    private
        bool m_ShouldWriteServerConfig = false;

    private
        bool m_ShouldWriteSchema = false;

    const bool WritingSchema() const {
        return this.m_ShouldWriteSchema;
    }

    private
        array<IConfigurable@> m_Contexts(0);

    private
        Server::chrono@ m_chrono;

    // Register a schema "$def" property to use globaly
    bool RegisterSchemaDefinition( const string&in name, const string&in value )
    {
        if( this.m_GlobalSchemaDefinitions.Contains( name ) )
        {
            if( m_Logger.get() !is null && m_Logger.get().warning.active )
                m_Logger.get().warning( "Failed to parse RegisterSchemaDefinition() for \"{}\" key name already exists!", { name } );
            return false;
        }

        meta_api::json::v2::json@ definition;
        meta_api::json::Error err;

        if( meta_api::json::v2::Deserialize( value, definition, err ) && definition !is null )
        {
            this.m_GlobalSchemaDefinitions.Set( name, definition );
            return true;
        }

        switch( err )
        {
            case meta_api::json::Error::SYNTAX_ERROR:
                if( m_Logger.get() !is null && m_Logger.get().critical.active )
                    m_Logger.get().critical( "Failed to parse RegisterSchemaDefinition() for \"{}\" syntax error!", { name } );
            break;
        }

        return false;
    }

    // This is parsed by python builders. do not change.
    const string __GetDefaultConfig__()
    {
        return """scripts/maps/bts_rc/default_config.json""";
    }

    void __LoadMapConfiguration__()
    {
        meta_api::json::Error err;

        if( m_chrono is null )
        {
            @m_chrono = Server::chrono();
        }

        if( !meta_api::json::v2::Deserialize( this.__GetDefaultConfig__(), m_defaults ) )
        {
            if( m_Logger.get() !is null && m_Logger.get().critical.active )
                m_Logger.get().critical( "Failed to parse config data! \"const string __GetDefaultConfig__()\"" );
            array<int> arr(0);
            arr[1]; // When SetException x[
        }

        if( !meta_api::json::v2::Deserialize( "store/bts_rc.json", this.m_json, err ) )
        {
            @this.m_json = meta_api::json::v2::json();
        }

        string buffer = "Error parsing \"scripts/maps/store/bts_rc.json\"\n";

        this.m_chrono.Stop();

        switch( err )
        {
            case meta_api::json::Error::OK:
            {
                snprintf( buffer, "Parsed map configuration JSON in %1:%2 seconds\n", this.m_chrono.Seconds, this.m_chrono.Miliseconds );
                break;
            }
            case meta_api::json::Error::FILE_NOT_FOUND:
            case meta_api::json::Error::EMPTY_INPUT:
            {
                this.m_ShouldWriteSchema = true;
                this.m_ShouldWriteServerConfig = true;
                this.m_SkipValidation = true;
                break;
            }
            case meta_api::json::Error::SYNTAX_ERROR:
            default:
            {
                break;
            }
        }


        g_EngineFuncs.ServerPrint( "==============================================================\n" );
        g_EngineFuncs.ServerPrint( "==============================================================\n" );
        g_EngineFuncs.ServerPrint( buffer );

        if( this.m_SkipValidation )
        {
            @this.m_json = this.m_defaults;
            g_EngineFuncs.ServerPrint( "No extenal config loaded. Skiping JSON Schema validation.\n" );
        }

        meta_api::json::v2::json@ skipValidation = this.m_json.ValueOrDefault( this.GetName() ).Remove( "skip_validation" );

        if( g_Debug )
        {
            @skipValidation = null;
            this.m_SkipValidation = false;
        }

        if( skipValidation !is null && bool( skipValidation ) )
        {
            this.m_SkipValidation = true;
            g_EngineFuncs.ServerPrint( "[WARNING] \"scripts/maps/store/bts_rc.json\" has set \"skip_validation\" to true!\n" );
            g_EngineFuncs.ServerPrint( "Problems will arise if the configuration is not correct.\n" );
        }

        g_EngineFuncs.ServerPrint( "==============================================================\n" );
        g_EngineFuncs.ServerPrint( "==============================================================\n" );

        if( MapLoading )
        {
            this.RegisterSchemaDefinition( "IConfigurable", """{
                "active":
                {
                    "type": "boolean",
                    "default": true,
                    "description": "Should this context be active?"
                }
            }""" );
        }
    }

    void Register( IConfigurable@ context )
    {
        if( m_Logger.get() !is null && m_Logger.get().debug.active )
            m_Logger.get().debug( "Initializing context {}", { context.GetName() } );

        if( context.GetName().IsEmpty() )
            if( m_Logger.get() !is null && m_Logger.get().critical.active )
                m_Logger.get().critical( "Got a IConfigurable with empty GetName method!" );

        for( uint ui = 0; ui < this.m_Contexts.length(); ui++ )
        {
            if( this.m_Contexts[ui].GetName() == context.GetName() )
                if( m_Logger.get() !is null && m_Logger.get().critical.active )
                    m_Logger.get().critical( "Got a IConfigurable with repeated GetName! \"{}\"", { context.GetName() } );
        }

        this.m_Contexts.insertLast( @context );
    }

    // Get a configurable context by name
    // return null if not found or is inactive.
    IConfigurable@ GetContext( const string&in name )
    {
        uint length = this.m_Contexts.length();

        for( uint ui = 0; ui < length; ui++ )
        {
            IConfigurable@ context = this.m_Contexts[ui];

            if( context.GetName() == name )
                return @context;
        }
        return null;
    }

    void __ValidateMapConfiguration__()
    {
        if( m_Logger.get() !is null && m_Logger.get().info.active )
            this.m_chrono.Restart();

        array<IConfigurable@> inactiveContexts(0);

        uint length = this.m_Contexts.length();

        if( MapLoading && !m_SkipValidation )
        {
            m_GlobalSchema.Set( "$schema", "https://json-schema.org/draft/2020-12/schema" );
            m_GlobalSchema.Set( "type", "object" );
            m_GlobalSchema.Set( "unevaluatedProperties", false );
                auto@ schemaProperty = meta_api::json::v2::json();
                    schemaProperty.Set( "type", "string" );
                    schemaProperty.Set( "description", "Reference to the JSON schema file used for validation and editor hinting." );
                this.m_GlobalSchemaProperties.Set( "$schema", schemaProperty );
            m_GlobalSchema.Set( "properties", this.m_GlobalSchemaProperties );
        }

        if( !m_SkipValidation )
        {
            for( uint ui = 0; ui < length; ui++ )
            {
                IConfigurable@ context = this.m_Contexts[ui];

                string schemaString = context.GetSchema();

                if( schemaString.IsEmpty() )
                {
                    if( m_Logger.get() !is null && m_Logger.get().info.active )
                        m_Logger.get().info( "Skipping context {} at priority {} which returned an empty schema.", { context.GetName(), ui } );
                    continue;
                }

                meta_api::json::v2::json@ config = this.m_json.ValueOrDefault( context.GetName(), null, true );

                if( m_Logger.get() !is null && m_Logger.get().info.active )
                {
                    int configCount = config.Count();
                    if( configCount > 0 )
                        m_Logger.get().info( "Validating {} external variables for context {} at priority {}", { configCount, context.GetName(), ui } );
                }

                meta_api::json::v2::json@ schema;

                meta_api::json::Error err;

                if( meta_api::json::v2::Deserialize( schemaString, schema, err ) && schema !is null )
                {
                    if( schema.Contains( "allOf" ) )
                    {
                        auto@ allOf = schema[ "allOf" ];

                        if( allOf.is_array() )
                        {
                            auto@ schemaProperties = schema.ValueOrDefault( "properties", null, true );

                            uint allOfLength = allOf.Length();

                            for( uint uia = 0; uia < allOfLength; uia++ )
                            {
                                auto@ allOfItem = allOf[uia];

                                if( !allOfItem.is_string() )
                                {
                                    if( m_Logger.get() !is null && m_Logger.get().error.active )
                                        m_Logger.get().error( "schema for {} contains \"allOf\" but value at index {} is not a string type!", { context.GetName(), uia } );
                                    continue;
                                }

                                string copyKeyName = string( allOfItem );

                                if( !this.m_GlobalSchemaDefinitions.Contains( copyKeyName ) )
                                {
                                    if( m_Logger.get() !is null && m_Logger.get().error.active )
                                        m_Logger.get().error( "schema for {} contains \"allOf\" with value {} at index {} but does not exists in the schema definition!", { context.GetName(), copyKeyName, uia } );
                                    continue;
                                }

                                auto@ definition = this.m_GlobalSchemaDefinitions[ copyKeyName ];
                                uint definitionLength = definition.Length();
                                for( uint uid = 0; uid < definitionLength; uid++ )
                                {
                                    auto@ property = definition[uid];
                                    uint propertyLength = property.Length();
                                    auto@ schemaProperty = schemaProperties.ValueOrDefault( property.Name, null, true );
                                    for( uint uip = 0; uip < propertyLength; uip++ )
                                    {
                                        auto@ val = property[uip];
                                        if( !schemaProperty.Contains( val.Name ) )
                                            schemaProperty.Set( val.Name, val );
                                    }
                                }
                            }
                            schema.Remove( "allOf" );
                        }
                        else
                        {
                            if( m_Logger.get() !is null && m_Logger.get().error.active )
                                m_Logger.get().error( "schema for {} contains \"allOf\" but is not an array type!", { context.GetName() } );
                        }
                    }
                    this.m_GlobalSchemaProperties.Set( context.GetName(), schema );
                }
                else
                {
                    switch( err )
                    {
                        case meta_api::json::Error::SYNTAX_ERROR:
                            if( m_Logger.get() !is null && m_Logger.get().critical.active )
                                m_Logger.get().critical( "Failed to parse GetSchema() for context \"{}\"", { context.GetName() } );
                        break;
                    }
                }
            }

            if( !meta_api::json::v2::schema::Validate( this.m_json, this.m_GlobalSchema, false, this.m_defaults ) )
            {
                if( m_Logger.get() !is null && m_Logger.get().warning.active )
                    m_Logger.get().warning( "Error validating some values for json. Using default values..." );
            }
        }

        for( uint ui = 0; ui < length; ui++ )
        {
            IConfigurable@ context = this.m_Contexts[ui];
            auto@ config = this.m_json[ context.GetName() ];

            if( m_Logger.get() !is null && m_Logger.get().info.active )
            {
//                m_Logger.get().info( "==============================================================" );
                if( config is null )
                {
                    if( m_Logger.get() !is null && m_Logger.get().warning.active )
                        m_Logger.get().warning( "Got empty json for \"{}\" is this intended by design? If so ignore this warning.", { context.GetName() } );
                }
                else
                {
                    m_Logger.get().info( "Registering context {} at priority {} with {} variables", { context.GetName(), ui, config.Count() } );

//                    if( m_Logger.get().trace.active && config.Length() > 0 )
//                        m_Logger.get().trace( "serialized config: {}", { config.ToString() } );
                }
//                m_Logger.get().info( "==============================================================" );
            }

            bool result = context.Register( config );

            if( !result )
            {
                if( m_Logger.get() !is null && m_Logger.get().info.active )
                    m_Logger.get().info( "Context {} set as inactive. Dereferencing...", { context.GetName() } );

                inactiveContexts.insertLast( context );
            }
        }

        // Remove inactive items separatelly since the above loop is ordered x[
        length = inactiveContexts.length();
        for( uint ui = 0; ui < length; ui++ )
        {
            this.m_Contexts.removeAt( this.m_Contexts.findByRef( inactiveContexts[ui] ) );
        }

        if( m_Logger.get() !is null && m_Logger.get().info.active )
        {
            this.m_chrono.Stop();
            m_Logger.get().info( "Validated all map configuration JSON schemas in {}:{} seconds", { this.m_chrono.Seconds, this.m_chrono.Miliseconds } );
            this.m_chrono.Restart();
        }

        if( this.m_ShouldWriteServerConfig && MapLoading )
        {
            File@ file = g_FileSystem.OpenFile( "scripts/maps/store/bts_rc_example.json", OpenFile::READ );

            if( file !is null )
            {
                if( file.IsOpen() )
                    file.Close();
                @file = null;
            }

            if( file is null )
            {
                @file = g_FileSystem.OpenFile( "scripts/maps/store/bts_rc_example.json", OpenFile::WRITE );

                if( file !is null )
                {
                    file.Write( """/**
*   This file has been generated by bts_rc and can be used for external configuration.
*   Simply rename the file to bts_rc.json so the map scripts validates this configuration file.
*   Use Visual studio code or any other editor that support schema validation to get more specific information on configuring the map.
*   The file "bts_rc_defaults.json next to this file is unused by the map but generated by it with all the default values from the map.
*   Check the web site documentation if you can't validate schema through a proper editor: https://mikk155.github.io/bts_rc/
**/
{
    "$schema": "bts_rc_schema.json",

    "map_config": {
        // Set true to skip json schema validation and improve loading time.
        // You MUST define everything from default config in here or exceptions WILL raise.
        // You MUST NOT use wrong variables or exceptions WILL raise.
        "skip_validation": false
    }
}
""" );
                    file.Close();
                }
            }
        }

        if( this.WritingSchema() && !m_SkipValidation )
        {
            meta_api::json::parser::Style schemaStyle = meta_api::json::parser::Style::AllMan;
            meta_api::json::parser::Indentation schemaIndentation = meta_api::json::parser::Indentation::OneTabSpace;

            // Write out schemas
            meta_api::json::v2::Serialize( this.m_GlobalSchema, "store/bts_rc_schema.json", schemaIndentation, schemaStyle );

            // Write out default values for reference
            this.m_defaults.Set( "$schema", "bts_rc_schema.json" );
            meta_api::json::v2::Serialize( this.m_defaults, "store/bts_rc_defaults.json", schemaIndentation, schemaStyle );

            if( m_Logger.get() !is null && m_Logger.get().info.active )
            {
                this.m_chrono.Stop();
                m_Logger.get().info( "Wrote to \"scripts/maps/store/bts_rc*\" in {}:{} seconds", { this.m_chrono.Seconds, this.m_chrono.Miliseconds } );
                this.m_chrono.Restart();
            }
        }

        @this.m_json = null;
        @this.m_defaults = null;

        if( !this.m_AllowReload )
        {
            @this.m_GlobalSchema = null;
            @this.m_GlobalSchemaDefinitions = null;
            @this.m_GlobalSchemaProperties = null;
        }

        @this.m_chrono = null;

        this.m_MapInit = false;
    }

    void __MapInitialize__()
    {
        auto chrono = Server::chrono();

        if( m_Logger.get() !is null && m_Logger.get().info.active )
            m_Logger.get().info( "Loading map configuration." );

        __LoadMapConfiguration__();

        if( m_Logger.get() !is null && m_Logger.get().debug.active )
            m_Logger.get().debug( "Map configuration file loaded." );

        RegisterContexts();
        this.Register( gpCharactersConfig );
        this.__ValidateMapConfiguration__();

        if( m_Logger.get() !is null && m_Logger.get().debug.active )
            m_Logger.get().debug( "Map configuration contexts validated." );

        uint length = this.m_Contexts.length();
        Pickable::__gpPickableInterfaces__ = { Pickable::ASPickableObjects() };
        for( uint ui = 0; ui < length; ui++ )
        {
            RegisteredContext( this.m_Contexts[ui] );
        }

        chrono.Stop();

        string buffer;
        snprintf( buffer, "Done with all map configuration in %1:%2 seconds\n", chrono.Seconds, chrono.Miliseconds );
        g_EngineFuncs.ServerPrint( buffer );

        if( m_Logger.get() !is null && m_Logger.get().info.active )
            m_Logger.get().info( "Map configuration initialized in {}:{} seconds.", { chrono.Seconds, chrono.Miliseconds } );

        if( this.m_AllowReload )
        {
            RegisterCommand( "update", "", "Updates the json config for all contexts",
            @CommandCallback( function( CBasePlayer@ player, array<string>@ arguments )
            {
                if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().info.active )
                    g_MapConfig.m_Logger.get().info( "Reloading all map configuration contexts." );

                auto chrono = Server::chrono();

                g_MapConfig.__LoadMapConfiguration__();
                g_MapConfig.__ValidateMapConfiguration__();

                chrono.Stop();

                if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().info.active )
                    g_MapConfig.m_Logger.get().info( "Reloaded all map configuration contexts in {}:{} seconds.", { chrono.Seconds, chrono.Miliseconds } );

                string buffer;
                snprintf( buffer, "Done with all map configuration in %1:%2 seconds\n", chrono.Seconds, chrono.Miliseconds );
                g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, buffer );
            } ), true, "json" );

            RegisterCommand( "reload", "<string context name>", "Updates the json config a specific context with the given name",
            @CommandCallback( function( CBasePlayer@ player, array<string>@ arguments )
            {
                auto chrono = Server::chrono();

                if( arguments is null || arguments.length() < 0 )
                    @arguments = { "" };

                IConfigurable@ ctx = g_MapConfig.GetContext( arguments[0] );

                if( ctx is null )
                {
                    if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().warning.active )
                        g_MapConfig.m_Logger.get().warning( "Could not reload unknown configuration context \"{}\".", { arguments[0] } );

                    g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Could not find context with name \"" + arguments[0] + "\"\n" );
                    return;
                }

                if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().info.active )
                    g_MapConfig.m_Logger.get().info( "Reloading map configuration context \"{}\".", { ctx.GetName() } );

                if( !meta_api::json::v2::Deserialize( g_MapConfig.__GetDefaultConfig__(), g_MapConfig.m_defaults ) )
                {
                    g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Failed to parse config data!\n" );
                    return;
                }

                @g_MapConfig.m_json = meta_api::json::v2::json();

                if( !meta_api::json::v2::schema::Validate( g_MapConfig.m_json, g_MapConfig.m_GlobalSchema, false, g_MapConfig.m_defaults ) )
                {
                    g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, "Error validating some values for json. Using default values...\n" );
                }

                ctx.Register( g_MapConfig.m_json[ ctx.GetName() ] );

                chrono.Stop();

                if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().info.active )
                    g_MapConfig.m_Logger.get().info( "Reloaded map configuration context \"{}\" in {}:{} seconds.", { ctx.GetName(), chrono.Seconds, chrono.Miliseconds } );

                string buffer;
                snprintf( buffer, "Done with configuration in %1:%2 seconds\n", chrono.Seconds, chrono.Miliseconds );
                g_PlayerFuncs.ClientPrint( player, HUD_PRINTCONSOLE, buffer );
            } ), true, "json" );
        }
    }
}

ASMapConfig g_MapConfig;
