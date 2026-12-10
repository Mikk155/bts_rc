# 09/12/2026
- Added ``env_credits`` with scrolling credits, per-caption screen fades and music.
- Added difficulty commands for runtime updates.
- Added item interactions through ``Use`` for ease of pickup, ammo handling and weapon redeployment.
- Fixed saw reload animation, weapon animations and sounds, shotgun cooldown and Uzi secondary attack.
- Fixed Panthereye pushing bsp models, Zombie Grenadier sliding and thrown flame velocity.

# 8/12/2026
- Engineer grunts that are not in combat will be notified when one of its sentry sees a enemy.
- Engineer's sentries can now autostart based on difficulty.
- Added HL2-style item pickup, throwing and dropping.
- Fixed weapon pickups that share ammo and updated the default configuration.

# 28/11/2026
- Added weapon_bts_chemlight (Chemical light stick) similarly to flares but uses the player's color config.
- Predict delay on high-latency players for flares, chemical lights and Night Vision of HEV suit, Sniper Rifle and Crossbow. to make the light effect not to "flicker"

# 06/11/2026
- Grenades can now be thrown as roll or not simply by alternating primary/secondary attack at any time when the pin is pull.

# 02/11/2026
- Exposed ``items.pickup_cone`` in json for pickup items view cone
- Increased ``items.pickup_cone`` from 0.8 to 0.95

# 01/11/2026
- Updated website.
- Added recursive submodule checkout to the GitHub Actions workflows.
- Added automated AngelScript formatting, license management, dependency inlining, and submodule cleanup to the build pipeline.
- Added optional packaging validation to the release build.
- Added a versioned pre-commit hook that runs the project checks and aborts commits when validation fails.
- Added new logger system using weak references for release optimizations.
- Added new M4 M203 model from TEX
- Mikk fixed the animations for the new model
- Raptor added temp animation to JSON (needs changed)
- Changed all models (massn, massn_opfor, hgrunt, hgrunt_alt, hgrunt_opfor, hgrunt_opfor_alt, rgrunt) to new m4 model
- rigged m4 m203 to have sd version for w, p and v models
- changed multiple objects from clipping to custom hullsize on the map (reduced clipnodes from 99.9 to 95.8)
- changed timing for some zombie spawns
- increased ammo for harder difficulties due to new enemy types
- fixed various models after adjustments
- changed geometry slightly in basement for power generator
- added new coloured walls for basement for locations to help with navigation
- fixed zombie in lab from being a monster_generic
- fixed scientist sequence getting stuck

# 30/10/2026
- changed retina sequence to a more "half-life" style, with it taking time to scan the player/scientist eyes
- changed zombie parasites to have purple blood
- changed reception desk at area 1 to have collision
- fixed reception desk more thoroughly at area 5
- gave human grunts some flashbangs
- fixed basement Doors
- made map textures full bright so they can be seen during Blackout
- adjusted flamethrower range with new json
- adjusted engineer sequence to be more fluid
- adjusted human grunt ambush

# 28/10/2026
- changed flares from inventory item to just a weapon_bts_flare for the new pickup system
- adjusted ammo deletion values to balance it a little better (more ammo on punished and medium)
- changed beretta sound
- changed sw637 sound
- changed mossberg sound
- changed uzi sound
- changed glock sound
- changed mossberg pumping volume
- updated bts_op_worker to have gloves
- updated models for bts_op_gus, bts_op_worker, bts_construction, bts_construction3
- changed hands for bts_op_worker

# 27/10/2026
- Fire resistance is now based on burn time rather than burn damage. bigger resistance equals to less burning time. The duration from config is first calculated with the victim resistance and then with the current difficulty.
- Added ItemMapping replacements. enemies will now drop their guns replaced with bts_rc's guns.
- Overhauled website & added a schema validator section to customize the simulation easly.
- Engineer models have been updated to have the sentry on their back
- Gonome models have been edited to have correct animations for deaths
- Panthereye has been given a blue skin like the Alpha, randomsied in map
- New and Improve Barney/Maintenance models included, created by Rusty
- New maintenance voice lines provided by Ooleg have been Added
- Scientist dialog in the Manual Doors has been adjusted
- the M2 Mounted Machinegun with HECU is now useable by the player
- Engineer sequence in Area 2 Loading bay has been fixed and adjusted
- Robogrunts now have different heads and eye colours for roles
- Gargantua Sequence has been adjusted and fixed
- Blackout in Basement now happens after a period of time.
- Area 1/2/4/5 have had updated skylight models, providing better scenery from the windows
- Black ops ambush has been fixed
- Doors added to Basement as a 'speedrunning Danger'
- fixed numerous non-func_detailed entities
- lab scenary in Area 1 has been adjusted with models and made larger
- lab in area 1 now has a sequence for the scientist to explain teleporting fragging is a hazard
- Cafeteria has hade slight adjustments to size, skylight and an additional entrance has been provided
- New Security guard in Cafeteria
- Re-added Scientist to B-201
- Osprey sequences have been adjusted to come from different directions
- Robogrunts have been given additional numbers
- Ventilation skylights have been adjusted slightly
- Otis scripted_sentence has been adjusted to actually work
- Area 5 Reception area has been adjusted to provide better navigation

# 25/10/2026
- Robo grunts, Enforcer, turrets and sentries has now 30% resistance to fire damage
- Players wearing a HEV suit will get 35% of fire resistance.
- Players wearing a Hazard suit will get 25% of fire resistance.
- Gargantua, Baby gargantua and map triggers can now fire this burning state. altogether with flares and flamethrower.
- You can now burn yourself if you're too close to a surface that's being shoot with flamethrower.
- Increased flamethrower's flame size accordingly to distance reach.
- Burning state is dynamic based on difficulty, players incinerate for lesser times in low difficulties and for longer times on higher difficulties while the opposite happens to enemies where players can burn enemies for longer times in lower difficulties.

# 20/10/2026
- Added an inventory system for map-placed items.
- Improved weapon pickup prompts: they appear when looking at a weapon, and each press of Use picks up only one weapon.

# 19/10/2026
- Reorganized weapon HUD slots and improved melee weapon feedback.
- Fixed flare and crowbar sounds and the medkit's position.

# 18/10/2026
- Added a shock discharge attack to the robotic grunt, with screen and glow effects.
- Improved flare visuals and feedback with glow, smoke, sparks, scorch marks, and looping sound.

# 17/10/2026
- Robotic grunts now emit smoke when taking damage, and flares produce smoke and sparks as they burn.

# 16/10/2026
- Implemented a flame entity that can set monsters and players on fire and burn them. this is triggered by touching active flares, flamethrower or a gargantua monster.
- Made HEV and Hazard have fire resistance which reduces flames damages in 20% and 10% accordingly to their class.
- Players can now burn themselves by using flamethrower too close to a wall or steping in flares.

# 12/10/2026
- Implement a dynamic equipment system that provides ammunition, armor and health based on player count.
- Removed various unused assets.
- Merge various model sequence and texture extensions

# 8/10/2026
- Added night vision scopes to sniper rifle weapon and crossbow weapon.
- Finish implementation of "Flashbang" grenades for blackops.

# 5/10/2026
- Implemented a custom credits entity and a player score report at the end of the playthrough.
- Said system has a means for server operators to retrieve player data from the map using JSON http://github.com/Sven-Community/map-bts-rc/wiki/datatracker

# 29/9/2026
- Dynamic ammo system now works with entity classnames instead of internal ammo names, meaning ammo will be dynamic for all weapon and ammo pickups. if the context is disabled by the config then the maximum value will be always used instead of connected players range with min/max values.
- Removed various unnecesary angelscript custom entities for ammunition items.

# 20/9/2026
- Sniper rifle now has night vision when zoom in.
- Added yellow coloring to some system chat messages.
- Fixed a issue where multiple players standing in a checkpoint makes only one player able to activate it.
- Replaced laser spot sprite from weapons to a more detailed sprite.
- Added new scope model and animations to sniper riffle and crossbow.
- Added a option to not enforce player models.
- Added custom display information. Enemy information can only be seen by HEV characters.
- Added chat roles i.e "[Scientist] mikk: hellog"
- Added tertriary attack to flare weapon for holding it on hand alo Cry of fear.
- Added a proper menu for newly join players to select a classification.
- Added a new equipment system using JSON for ease of use/balance.

# 21/8/2026
## Scripts
- Unified firearm hitscan behavior under `ASBullet`, including HEV ammo warnings, JSON-controlled accuracy, spread, range, rate of fire, spawn ammo, iron-sight accuracy, and empty-fire cooldowns.
- Added shared throwable handling, grenade rolling, M79 trajectory previews, monster-burning flames, weapon laser lifecycle fixes, and medkit recharging through health stations.
- Fixed flare placement, Glock bodygroups, Uzi secondary fire, M16 grenade-loading and automatic accuracy, SAW reload animations/bodygroups, scoped weapon view models, and crossbow ADS behavior.
- Moved player characters and voice profiles into configuration, added character/classification debug commands, made item tracking optional, and made melee push targets configurable.
- Reorganized firearms by weapon family, simplified zombie variants, completed logger and command registry fixes, and centralized map precaches.

# 18/8/2026
## Scripts
- Rewrite & restructure of the random equipment system to a simpler and more flexible json context.

# 11/8/2026
## Scripts
- Added a null-safe dynamic ammo pickup helper and a command for testing scaled ammo values.
- Removed the `item_bts_` prefix from item script filenames while preserving entity class names.
- Optimized item tracking, inventory updates, MOTD generation, and map/disconnect cleanup.
- Optimized and simplified parasite, snapbug, scientist revival, and zombie grenadier logic.
- Fixed snapbug cleanup and zombie grenadier damage-mask and melee knockback handling.

# 10/8/2026
## Scripts
- Weapons now displays lighting on firing.
- Weapons now displays trace effects on firing (Visible in first person now).
- Weapons now displays bubble trails under water.
- Weapons now has proper accumulative kick back.
- Swapped some effects map-wide broadcasts (`MSG_BROADCAST`) to Potentially Visible Set broadcasts (`MSG_PVS`).
- Added an admin command ``bts_rc weapon infinite_ammo`` to global toggle infinite ammo of weapons and flashlight.

# 9/8/2026
## Scripts
- Replaced fire arms shooting structure to be more flexible and maintainable.
- Exposed multiple weapon variables to json.

# 27/7/2026
## Scripts
### Flashlight System Overhaul & Refinement
- System Restructure: Migrated the flashlight logic to a child of ``ASWeaponConfig``. This enables external JSON configurations and drastically reduces code duplication.
- Enhanced Rendering: Added a dynamic glow sprite effect directly onto the flashlight's light spot.
- Improved view and player models so now update dynamically to reflect the flashlight's current state in the form of a light cone.
- Universal Quick-Deploy ``F`` (``impulse 100``) Players can now deploy the flashlight from any weapon at any time. The system automatically selects the first available weapon with flashlight ammo, playing the deployment animation before turning the light on. if no weapon is equiped it will play a switch sound.
- Contextual Shortcuts: Quick-deploy ``F`` (``impulse 100``) automatically skips weapon selection if the currently equipped weapon already has flashlight ammo.
- Kept full support for toggling the flashlight via secondary attack while a compatible weapon is active.
- Smart Fallbacks: Pressing the quick-deploy key when no flashlight-equipped weapons are owned will automatically equip flares or the flare gun instead.
- Automatic Reloading: Fixed an issue where the flashlight would fail to reload when empty. Triggering the flashlight via quick-deploy or secondary attack with an empty clip now properly initiates a reload.
- Animation Fixes: Resolved underlying animation glitches during reload and deployment states.
- Reload Interruption: Reloading any weapon now automatically shuts down the flashlight, requiring the player to re-enable it once the reload animation completes.

# 17/7/2026
## Scripts
- Refactored laser spot structure to a `ASWeaponConfig` system child which allows `json` external configuration.

# 14/07/2026
## Scripts
- Reused one laser spot entity per player slot instead of recreating it whenever the Desert Eagle is deployed.
- Added a tertiary-fire laser toggle that remembers its state across weapon holsters.
- Fixed the standalone flashlight remaining active after switching or dropping it and prevented interrupted battery reloads from granting a full charge.
- Corrected M4 and suppressed M4 animation sequences for fire-mode changes, reloads, draws, firing, and idles.
- Fix panthereye pushing non-character targets. (i.e doors)

## Pages
- Fixed and improved the changelog section.

## Map
### Intro
- added jpolito voiceline for Intro dialog
- added ooleg voiceline for intro barney
- added yomustdie voicelines to scientist
- added PJC_ voiceline for Dr Keller Replacement
- added yomustdie for hologram replacement
- added new indication for hellbound button
- added four-nines music for intro and loading area
- added ryors model for the weapon display
- added otis sd with helmet model for intro
- added skip button for intro sequence
- added new geometry to help the map feel more blackmesa

### area 1
- added new geometry to tram station help the map feel more blackmesa
- added new layout for dorms lobby
- updated dorms signs
- added additional cameras for dorms
- added hecu/blops insertion point into cafeteria
- added emergency access button to maintenance shaft for cafeteria shutter
- added additional lockers to dorms personnel facilities
- added scientist telefrag scene
- added ventilation shaft between turbine research and ventilation junction
- added gear location randomiser between area 1 and 4 on higher difficulties
- added additional details to flesh out lab a little better
- added better geometry between dorms east wing and personnel facilities
- added grunt warning sound to the grounds breaching
- added scientist survivor to dorms west wing
- added corridor to library to dorms west wing
- added extension to cafeteria kitchen + shutter for kingpin protection
- added better randomiser for hazard selecton
- added button to maintenance shaft entrance to avoid npcs openning
- added better handling of the retina scanner at the tram station
- added ventilation between stairwell and ventilation junction
- added ammunition and supplies to A-105
- added ryors skins to keycards
- added timetable in dorms lobby for detail
- added better lighting to airlock
- added detailing to shelf models
- added sequence to both security doors for military to breach the door
- added new requirement for tentacle sound
- added food trays and paper to the cafeteria details
- added pots for the kitchen detailing
- added higher fps rate for steam to look more realistic
- wall signage added for better navigation

### Area 2
- expanded truckbay area 1
- expanded elevator lobby
- expanded warehouse 3
- added overhead ventilation connecting to stair well, manual doors and warehouse 1
- added additional entrance to warehouse 1
- added corridor to yard managers office
- added maintenance worker who explains about the generator and keycard
- added better generator model
- added additional detailing
- added catwalk around warehouse 1
- added better detailing to surface location
- added osprey landing sequence as a warning for military
- adjusted lighting for warehouse 1
- added ventilation shaft between corridor and elevator lobby
- fixed barnacle issue
- added additional details to warehouse junction
- added gargantua sequence
- added breakable boxes counters for more realistic breaking
- added refill crate to warehouse 1 and 2
- added gargantua event to warehouse 1 and 2
- fixed ramp issue warehouse 1
- moved m2 emplacement from warehouse 2 to 1
- fixed radio positions
- added radio dialog
- added shutter to security office at manual doors
- added dialog for scientist and barney
- fixed truck ambush truck glitching
- fixed navigation as per 5.27
- expanded stairwlel for better navigation as per 5.27
- optimisation done around the map via clipping, hull2 and skip/noclip

### area 3
- moved armoury keycard to canal
- added water access for canal
- added better generator model
- moved zapping hazaard to generator room as per water
- better navigation as per 5.27
- fixed elevator with sparks method
- added construction with custom dialog
- removed slops and replaced with stairs for better navigation as per 5.27
- added additional power cell to basement next to maintenance office
- added maintenance worker dialog explaining keycard locations
- added security office for elevator repair
- added 50/50 chance for zombie on the elevator
- added zombie dying and background shots to explain the maintenance worker death
- power generator required to activate the final bridge now
- alarm sound added for when the bridge gearbox is repaired
- moved around the crates in the acid to be more varied
- overhead crate now blocks the bridge when generator power is not activated
- removed doors for better navigation as per 5.27
- fixed catwalk width on vehicle overpass
- added security office to vehicle overpass
- added ladder with security gate similar to opposing force
- added speed changevalve for elevator, faster speed on lower dif, slower on higher dif
- maintenance worker added to vehicle overpass
- trucks moved to avoid stuck issues with npcs
- trigger master added to have better triggering methods
- added additional cover to the corridor leading to area 4
- signage added for area 3
- HECU given geometry change, elevator by security office for additional breach
- Enforcer boss fight location changed
- Blackops given additional fassn's
- Blackop Gonomes and zombies added to basement
- Sandbag and sentry positions added to basement
- Cleansuit vista fixed, acid slowly rises over time
- flare ammo moved to better location
- barnacles adjusted slightly
- better node placements for better navigation as per 5.27
- doors made wider for better navigation as per 5.27

### area 4
- signage added for better navigation
- wall signage added for better navigation
- chemical lobby adjusted slightly
- storage spawn at personnel facilities moved to chemical lobby
- storage closet added in chemical lab requiring explosives or scientist
- chemical lab warning sound added
- better node placements for better navigation as per 5.27
- additional lockers added to perosnnel facilities at both sides of area 4
- restroom overhaul
- armoury doors, room 2 - slightly changed for better navigation as per 5.27
- better detail to why the door is dented
- armoury lobby overhaul
- armoury firing range overhaul
- armoury door added with keycard reuqired on tortured
- tram failure added
- tram station has now got a power box that needs repaired to fix tram
- elevator openning changed
- added additional path between armoury doors and chemical lobby
- flamethrower or m79 added to secret locker room
- lockdown lights added to various areas along with alarm sounds
- grunt warnings added to area 4 breach
- additional military sequences added
- fixed 'override ai' sequences
- fixed breaching sequences
- added zombie gunners to higher diffiuclties in the armoury doors
- additional vent added to security office storage between area 5 vent junction and warehouse
- server room explosion adjusted
- gonome throw moved from chemical lab to another location
- gonome window jump fixed and adjusted
- sentry and turret spots adjusted
- scientist added explaining where the keycard is
- scientist added explaining the turret issue in armoury doors
- overhauled elevator
- lockdown updates sounds in area 1 and 4
- lockdown dialog given to grunts

### Area 5
- will fill this out later

### Misc
- will fill this out later

# 12/7/2026
- The website was updated to replace JavaScript scripts with TypeScript scripts for ease of use and maintenance.
- Updated & re-organization of various documentation structures.
- Added github wiki section in the project workspace for ease of use including a workflow to automate upload of wikipedia.
- Updated various instructions and general documentation to be more clear and concise.

# 6/7/2026
- Integrated all remaining firearms, heavy weapons, utility weapons, and projectile entities into the new config-driven architecture (`ASWeaponConfig`, `BTS_Weapon`, `BTS_FireWeapon`).
- Customized M249 SAW belt lengths, Crossbow zoom HUD layouts, and Hand Grenade throwing velocity ranges.
- Swapped projectile trace beams, lights, and smokes for M79 rockets, hand flares, and flamethrower fire from map-wide broadcasts (`MSG_BROADCAST`) to Potentially Visible Set broadcasts (`MSG_PVS`).

# 5/7/2026
- Ported weapon_bts_broom and weapon_bts_spanner to the new melee entity system.
- Ported weapon_bts_beretta to the new firearms entity system (BTS_FireWeapon / ASWeaponConfig).

# 30/6/2026
- Added various player models (Requires download from MEGA)

# 27/6/2026
- Rewrited panthereye with optimizations and expose multiple settings to json

# 23/5/2026
- Rewrited robogrunt soldier, robogrunt boss, engineer zombie and engineer grunt (Sentry spawner) to our new EntityOverriden system which brings strong optimizations.

# 15/6/2026
- Add github wiki
- Add documentation for the DeathDrop system

# 13/6/2026
- Fixed snark monsters spawning bouncy/floating blood puddles when killed.
- Configured a smaller custom blood puddle size for snark monsters.

# 9/6/2026
- Optimized death drop system.

# 26/5/2026
- Removed weapon_shockrifle from being equipable.
- Added a dynamic ammo system rather than randomization on pickup it will be based on the player count.

# 17/5/2026
- Updated logging system to use less cpu so it can be keept for release version.
- Updated json system to a more safe, stable and reliable system.
- Moved multiple hardcoded variables of various structures into json configuration.

# 6/5/2026
- Lowercase many asset files to prevent issues on Linux servers

# 5/5/2026
- Updated various structures to have default values in case json fails
- Headcrabs now are always detached even if they're dead
- Radiation damage will be reflected on the health for players not wearing a HEV/Hazard suit
- Hazard suit starts always at max armor
- Hazard suit always deduct 3 of armor every time is hit
- Hazard suit can now use wall chargers (fixed issue)
- Flashlight and night vision is locked while busy (reload, attack etc)

# 3/5/2026
- Added .clang.format support and global formater (Disabled for now due to lack of features)
- Moved laser sentry code to an optimized structure
- Added many custom monster updates by Nero
- Refactored and optimized many hook structures
- Allow admins to use impulse 101 regardless sv_cheats

# 27/4/2026
- Added weapon_bts_pipewrench (custom due to sk_plr_wrench not working.)
- Fixed flashlight being able to be toggled when busy (attack, reload etc)

# 26/4/2026
- Using weapons will now emit audible sounds to monsters. they can hear you!
- Added weapon_medkit replacement
- Added weapon_crowbar replacement
- Added env_commentary entity for developer commentary
- Fixed multiple null pointer issues
- Optimized multiple structures

# 17/4/2026
- Set up github website.

# 16/4/2026
- Reworked melee weapons

# 15/4/2026
- Refined melee weapons, added the poolstick, and made headcrabs react to melee hits with a shove.

# 8/4/2026
- Restored HEV night vision and added suit and cleansuit pickups.
- Improved player classification and added a menu for choosing a class.

# 5/4/2026
- Pressing the flashlight key now selects a suitable flashlight weapon when needed, and checkpoint respawns restore the player's equipment.
- Players without a selected class now receive one automatically.

# 30/3/2026
- Improved player voice responses, including lines played on death.

# 20/1/2025
- Night vision now powers on gradually, and flashlight batteries can be recharged with secondary attack.
- Flashlight-equipped weapons can start with different battery levels.

# 14/1/2025
- Armor limits now vary by player class.

# 9/1/2025
- Added animation and sound feedback when recharging flashlight batteries.
- Added ricochet sounds and impact sparks for weapons.

# 23/12/2024
- Added a night-vision helmet.
- Added randomized squad and item placement for Shuffle-style runs.

# 22/12/2024
- Added an in-game objective-item tracker so the team can check who is carrying key items.
