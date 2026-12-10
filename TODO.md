# TO-DO List

This file contains the list of to-do in the project.

---

<!-- Python will insert the completion bar by finding the next comments.-->
## Completion Progress
<!--CompletionBar-start-->
> ![](https://geps.dev/progress/82.66666666666667?barColor=53da0b)
<!--CompletionBar-end-->

---

# Updating the file

> ## Please be organized when updating this file.
> - Add a prefix of "``- [ ] ``" to mark a goal.
> - Add a ``x`` inside it when a goal is completed "``- [x] ``"
> - Link to issues if applicable.
> - Each prefixed item is a goal and all the content in the next lines (If applicable) must go using the prefix "``    > ``" for example:
>   ```
>   - [x] Add new CCharacter "bts_scientist7"
>       > because of...
>   ```
> - Run ``src/main.py`` to generate roadmap graph and organize completion of goals.
---

# Pending
- [ ] Add timed concuss on robot boss push
    ```C++
    NetworkMessage message( MSG_ALL, NetworkMessages::Concuss );
        message.WriteFloat(15);//yall
        message.WriteFloat(-15);//pitch
        message.WriteFloat(15);//roll
    message.End();
    ```
- [ ] In test chamber use trigger_auto to enable nomedkit cvar and fix hud
- [ ] Python checkers should generate a server.cfg with timelimit and that. so to also allow not python checkers DSs to run the map indefinitelly without the entities in the bsp.
- [ ] Create a temporal event folder for python tests in "release" mode.
- [ ] When releasing scripts copy all script contents into main.as where they are included to not have a endless script inclusion messages.
- [ ] Share the grenade-launching behavior between MP5, M16, and grenade-launcher variants without duplicating weapon logic.
- [ ] Expose a reusable item-pickup helper for weapon pickups such as flare ammo, including pickup messages, sounds, and removal behavior.
- [ ] Merge duplicated weapons such as both SAW, some M16/MP5 etc that are very similar except for specific things (Inheritance).
- [ ] Move all remaining hardcoded variables from weapons to json (some doesnt use the config Kickback method, trained/regular cooldowm etc)
- [ ] Remove trace effects from m16 and the likes if ASBullet already covers them.
- [ ] Use weapons::SetCooldown where single cooldown variables are updated with hardcoded numbers so the three attack type cooldows are set.
- [ ] have release workflows/python to zip scripts with mega assets.
- [ ] Replace the crowbar's custom thrown-damage hook with a IThrowable interface where appropriate, and identify any other melee weapons that should be throwable.
- [ ] remove the additional hooks in medkit/crowbar and use config class
- [ ] Remove custom weapon hand grenades, override vanilla grenades.
- [ ] if python tests local run and fails instead of enter to exit do enter to retry, maybe don't clean up last DS messages if the build fails
- [ ] Use item display name instead of item name for item_tracker collection chat message.
- [ ] Replace the `DMG_DROWN` alias used as `DMG_BTS_WEAPON` with a verified, non-conflicting damage marker.
    > `entities/monsters/monster_parasite.as` also uses `DMG_DROWN` for actual drowning damage.
- [ ] Move player targeting and enemy-information display settings from `Hooks/PlayerThink.as` into an `IConfigurable` context.
- [ ] Make monsters face the sentry location before entering the sentry-spawn animation.
    > `entities/monsters/engineer_sentry.as`
- [ ] Fade the flashlight spot when its trace has no valid surface to illuminate.
    > `entities/weapons/config/ASWeaponLightConfig.as`
- [ ] Make bullet sound insertion configurable by weapon pattern so silenced weapons do not emit the regular player/combat sounds.
    > `entities/weapons/base/shared/bullet.as`
- [ ] Move the default weapon flags into the weapons configuration context instead of keeping them as a global default.
    > `entities/weapons/base/BTS_Weapon.as`
- [ ] Revisit the Sven Co-op 5.27 compatibility work: remove the ammo drop-type macro when the engine fix is available and pass the checkpoint entity to `Revive` if the API supports it.
    > `gamemodes/dynamic_equipment.as`, `entities/point_checkpoint.as`
- [ ] Verify the panthereye's maximum leap-distance behavior and remove the stray duplicate semicolon after issueing it.
    > `entities/monsters/panthereye.as`
---

# Completed
<!-- Python will move the completed goals from above to here.--->
<!--CompletedGoals-start-->
- [x] Pulish engineer sentry spawner which at the moment is a rare spawn.
- [x] Check attacker relationship at env_flame ignite.
- [x] have a json editor and schema validator at website to generate a config file without default values (and a option to have them all for raptor setup)
- [x] Reuse the default flare configuration for the flare gun and route its ammo pickup through the shared pickup behavior.
    > `entities/weapons/Explosives/flaregun.as`
- [x] Fix test chamber not spawning all type of canister zombies (use trigger_changevalues as modified in bsp file.)
- [x] Rotate ASFlare angles when created with flaregun
- [x] Add gravity to flaregun ASFLares
- [x] Purge all sequence and texture model extensions with modelguy
- [x] Implement IConfigurable in data tracker to disable it by default and document propertly the wiki.
- [x] Use EHandle on item_tracker instead of CItemInventory. maybe make a helper getter to safely cast.
- [x] Add label/section in command log
    > [Information] Registering command infinite
- [x] Pulish black ops flashbangs which at the moment is a rare throw.
- [x] weapon flashlight not turn off when flashlight power run out.
- [x] json global property "skip_validation" to completelly skip schema validation. this will save loading time at expense of must-know what to do. make sure to spit skip_validation to false in the store/ config so it's noticeable.
- [x] Remove all ``gp`` prefixes to ``g_`` to non properties declarations.
- [x] Fix schema error of items not pasing their type defined in parent
    > [Error] <root>->dynamic_equipment->weapon_bts_sbshotgun expected "type" at schema but is undefined!
    Moved to Issue [#132](https://github.com/Sven-Community/map-bts-rc/issues/132)
- [x] Add a chrono since map started and ended for player data storage.
- [x] Add crossbow sprite when zoom in to sprite txt file.
- [x] Remove various json ValueOrDefault use opIndex when the value type is known as strict type (i.e string and bool)
- [x] zombie uncrab skip zombies with spawnflag 16 (prisoner) for test chamberr
- [x] Issue when droping laser/flashlight guns and not having other guns in inventory, the laser/spot remains active.
- [x] Fix all angelscript warnings
- [x] Use json v1 to track player data in difficulty modes, hellbound etc and have a custom entity to show progress of current connected players ~~and historical top players.~~
- [x] Add ``$i_puddleskin`` at blood puddle context to allow mapper-set skin colors on monsters (Requires system to track squadmaker-to-child custom keyvalues)
- [x] Dont set on fires with flamethrower enemies such as robots turrets and other machines
- [x] Add ``$i_bloodcolor`` at TraceAttack method to spit mapper-set blood colors (Requires system to track squadmaker-to-child custom keyvalues)
    ```C++
    NetworkMessage message( MSG_ALL, NetworkMessages::CreateBlood );
        message.WriteCoord(-143);//x
        message.WriteCoord(601);//y
        message.WriteCoord(-1559);//z
        //https://github.com/baso88/SC_AngelScript/wiki/Temporary-Entities#palette-1
        message.WriteByte(251);//color
        message.WriteByte(255);//sacle
    message.End();
    ```
- [x] **Flamethrower**: Emit a dynamic light (`DLIGHT`) while monsters are burning.
- [x] Pass squadmaker entity if valid to EntityOverriden::AddEntity to pass squadmaker custom keyvalues such as:
    ```C++
        bool AddEntity( uint index, CBaseEntity@ entity, CustomKeyvalues@ ckv, CBaseMonster@ monster ) override
        {
            if( ckv.GetKeyvalue( "$i_use_flashbang" ).GetInteger() != 1 )
                return false;
    ```
    OR refactore the method.
- [x] Fill weapon clips based on random range from zero to the max current rgAmmo.
- [x] Implement dynamic ammo system in PlayerCollect hook.
- [x] dynamic ammo should use a classname-based find rather than internal ammo name.
- [x] remove whatever was left in scriprs/maps/bts_weapons
- [x] remove various custom ammo that are otherwise duplicates
- [x] remove custom ammo types i.e flamethrower could use gauss ammo name
- [x] Add a deathdrop test iterating through everything and spawning them all to validate over bad ent classnames.
- [x] add missing things to FGD
- [x] add laser to default revolver (it was discussed before i think gamit was working on it)
- [x] update laser spot sprites.
- [x] Add ChatColor to system messages (Taken checkpoint, collected item, joined simulation, etc)
- [x] **Sniper Rifle**: Upload and update the scoped view model used while zooming (`models/v_m40a1.mdl`).
- [x] implement ChatRoles plugin for bts clases ([Scientist] <netname>)
- [x] use CTextMenu for observer class selection.
- [x] add the scope sniper/crossbow models that are left.
- [x] checkpoint ignore non classified players (they should first select class in observer menu)
- [x] have the flare holding animation as player light source (need model anim)
- [x] move to src/precaches.json models in the map that has the targetname "PRECACHE" and notify raptor.
- [x] Reimplement the whole hev fvox updates for hev characters (Update ASBullet::DeduceAmmo).
- [x] Add "active" checks to all loggers that may not have it.
- [x] Implement ASBullet to all fire arms.
- [x] Fix loggers with only one item in the array formating the message with an additional ``}`` not removed from the message.
- [x] Replace ASBullet's g_Engine.trace_* to g_Utility's GetGlobalTrace.
- [x] RegisterCommand rename class to ASCommand and create a method for RegisterCommand.
- [x] CommandContext should print help for specific commands in the argument 1 if it's a section i.e "bts_rc weapon" should print all commands in the weapon section.
- [x] Maybe reuse weapon melee distance configs into ASBullet
- [x] weapon json variable int[2] for default ammo min/max on spawn (clip ammo check)
- [x] weapon json variable int[2] for default secondary ammo min/max on spawn
- [x] replace all FireBullet( & FireBullets( to ASBullet pattern
- [x] Remove all ``g_EngineFuncs.ModelIndex`` where applicable.
- [x] Split weapons from the Firearms directory to new or existent folders like pistols/, rifles/
- [x] Optimize & simplify monster_zombie_parasite
- [x] Optimize & simplify monster_zombie_gunner
- [x] Merge in player_voices into CCharacter [#37](https://github.com/Sven-Community/map-bts-rc/issues/37)
- [x] Debug command to show and select a CCharacter.
- [x] Create a IThrowable interface that enforces to set various variables and a Throw(IThrowable@) method for handling all the logic using the ASWeaponConfig defined variables with the IThrowable interface.
- [x] **Flare / Flare Gun**: Fix projectile world model (currently invisible or stuck inside the world geometry).
- [x] **Glock Auto/Semi**: Fix bad bodygroups (`glockf17`).
- [x] **Uzi**: Add secondary attack to shoot a single bullet per click.
- [x] **Uzi Silencer**: Review or implement behavior.
- [x] **M16 & M16 with Grenade Launcher**: Fix secondary attack hold not playing the grenade loading animation.
- [x] **M16 & M16 with Grenade Launcher**: Fix semi-to-full auto accuracy (make full-auto accuracy significantly worse).
- [x] **M16 & M16 with Grenade Launcher**: Merge standard and silenced versions into a single class or use inheritance.
- [x] **M16 Grenade Launcher Silencer**: Review or implement behavior.
- [x] **SAW**: Fix bodygroup not updating after reload (they remain empty).
- [x] **SAW**: Fix paused animation (missing the bullet-feeding animation from the original SAW).
- [x] **Flamethrower**:  Fix bad view offset.
- [x] **Flamethrower**:  Implement a class to set monsters on fire. [#87](https://github.com/Sven-Community/map-bts-rc/issues/87)
- [x] **Sniper Rifle**: Assign a different view model when using zoom. [#72](https://github.com/Sven-Community/map-bts-rc/issues/72), [#87](https://github.com/Sven-Community/map-bts-rc/issues/87)
- [x] **Grenade**: Implement grenade roll as a secondary attack.
- [x] **Crossbow**: Remove zoom after firing.
- [x] **Crossbow**: Hide the view model when aiming down sights (ADS).
- [x] **Iron Sights**: Implement to improve accuracy across weapons.
- [x] **Grenade Launcher Iron Sight**: Add a drop trajectory/probability preview view.
- [x] **357**: Implement laser spot.
- [x] **357**: Disable firing while reloading.
- [x] **Flashlight Weapon**: Fix ammo sprite bug (it has no primary ammo, but the sprite bugs out); change secondary ammo to primary using `BaseClass` calls.
- [x] **Firearms**: Use a "miss" cooldown when there is no ammo.
- [x] Restore the laser after reload finishes if it was active before.
- [x] Make the laser activate automatically after the deploy phase finishes.
- [x] **SetThink Weapons**: Purge old weapon thinks and transition to `BTS_Weapon` schedule callbacks.
- [x] Flashlight/Laser shutdown on panthereye's freeze attack.
- [x] Relocate the play sound of ``"bts_rc/fvox/ammowarning.wav"`` in low ammo grenade launcher to a composition namespace [#80](https://github.com/Sven-Community/map-bts-rc/issues/80)
- [x] Expose to JSON weapons rate of fire
- [x] Expose to JSON melee weapon list of monsters that can be pushed (additional to headcrabs)
- [x] make item tracking optional
- [x] add a command registry entry to test changing classification (Maybe CTextMenu?)
- [x] make medkit to not automatically recharge, only using health stations [#97](https://github.com/Sven-Community/map-bts-rc/issues/97)
- [x] move player characters to default config
- [x] Expose to JSON remaining weapons accuracy cone
- [x] Optimize & simplify monster_parasite
- [x] Optimize & simplify monster_snapbug
- [x] Optimize & simplify scientists.as
- [x] Optimize & simplify monster_zombie_grenadier
- [x] Optimize item_tracker (Maybe Re-Implement partially the branch prototype view)
- [x] remove file name prefix to item_bts*
- [x] Make a helper for dynamic ammo returning default value if dynamic ammo is nullptr
- [x] Move ascurl version checker code to a single file to use the preprocessor in the ``#include`` directive only.
- [x] Fix all angelscript warnings
- [x] Expose to JSON weapons accuracy cone
- [x] "*Hardcode*" deathdrop list names in schema as only what the map uses would work.
- [x] Move blood sprites from trace attacks to mikk/folder for reuse
- [x] **Shotgun / Shotgun SD**: Fix bad bodygroups (`shotgunsd`).
- [x] **Bad hands group**: Fix or update hands model/rig.
- [x] flare **Bad hands group**: Fix or update hands model/rig.
- [x] shotgun **Bad hands group**: Fix or update hands model/rig.
- [x] uzi silencer **Bad hands group**: Fix or update hands model/rig.
- [x] glock auto/semi **Bad hands group**: Fix or update hands model/rig.
- [x] m16 glauncher silencer **Bad hands group**: Fix or update hands model/rig.
- [x] m16 glauncher **Bad hands group**: Fix or update hands model/rig.
- [x] **Bodygroup Hack**: Remove the two duplicate bodygroup hacks located in `ASWeaponConfig::PlayerThink` and `WeaponOverrider`.
- [x] Remove weapon_bts_ prefix from angelscript files
- [x] move repeated precache calls into precaches.json and maybe have a python check to find precaches in the scripts based if they exists in precaches.json to warn the user to remove their added calls as these assets are always precached.
- [x] Reimplement item mapping

---
