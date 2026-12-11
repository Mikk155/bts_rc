# Testing guide lines

### Map Logging

The map includes their own logging system which can be configured in ``svencoop\scripts\maps\store\bts_rc_log_schema.json``

#### Example:

```json
{
  "file": true,
  "active": true,
  "$schema": "bts_rc_log_schema.json",
  "map_config":
  {
   "info": true,
   "trace": false,
   "warning": true
  }
}
```

> Due to the game's API limitations this file is strictly read/write in ``svencoop`` and can not use our event folder.

Refeer to the json schema that is generated when running the map.

When enabling ``file`` a ``bts_rc.log`` will be generated next to the json in the store folder with a format similar to:
> 08/11/2026 17:35:04 [bts_rc] [deathdrop] [Trace] "Blackops" 12.5 percent of droping grenade.
Please, Enable relevant log levels or the desired contexts when reporting bugs.

---

### When testing the map through a local Git installation keep in mind:

- ``#if SERVER`` directives and it's content are completelly disabled from the source upon a release. it's gets translated to ``DEBUG`` which the game does not defines so it's ignored code.
- The variable ``g_Debug`` is ``TRUE`` while when a release is made it gets set to ``FALSE``.
- ``g_Debug`` in ``TRUE`` forces some contexts to be active regardless of JSON config which includes but is not limited to:
    - Item tracking (E+R) motd is shown.
    - Weapon names on HUD upon deploy are shown.
    - Data Tracker (JSON stats output for server ops) is track and writted.
    - Json can be reloaded by command regardless of if the config allows it.

### Before testing

Document at least the following information before starting:

- The Sven Co-op build version.
- The map scripts version
  > This is displayed in the chat when connecting or explicitly writed in utils.as as
  ```C#
    const SemanticVersion g_ScriptsVersion( 4, 11, 1 )
  ```
- Branch name. (if applicable)
- Whether the test is using debug or release scripts.
- The map's difficulty, Hellbound state and number of players.
- The active JSON configuration if customized.
- The exact steps that caused the problem.

### Must-do testing

The following checks should be performed for any significant change:

- Restart the map after modifying scripts or JSON files.
- Test in release-like conditions. Debug-only features must not alter the release behavior or remain visible to normal players, `g_Debug`  and `#if SERVER` conditions enabled and disabled. Use ``src/tools/toggle_debug.py`` to toggle state.
- Test at least one human player and, when relevant, one bot.
- Test reconnecting and changing character or class.
- Check the server console and `bts_rc.log` for errors/warnings.
- Verify that invalid or missing JSON values are not commited.
- Test the change in a local server and, where possible, on a dedicated server.

Debug is useful for diagnosis, but it is not a substitute for release testing. Some systems, including item tracking, weapon information, the data tracker and JSON reload commands, can behave differently while `g_Debug` is active.

### Test chamber

The test chamber is intended for controlled testing of entities and systems. Load `bts_rc_test_chamber` and use the available test facilities.

The map source is available with the assets at MEGA.

### JSON configuration testing

When a configuration is changed, verify:

- Valid values produce the documented behavior.
- Missing or invalid values do not crash the map.
- Numeric values are within reasonable limits and boolean values are not strings or numbers when a JSON boolean is expected.
- Numeric values when expected ``float`` are not ``integer``s. If a value is a float use a decimal, This is not obligatory but keeps things easy to understand.
- The `allow_reload` setting behaves as documented.
  - `json update` reloads every context.
  - `json reload <context>` reloads only the requested context.
  - Reloading the context changes active behavior without restarting the map.

### Load and multiplayer testing

For changes that affect entities, players or map-wide state, test:

- One player and multiple players.
- Players joining before and after the simulation starts.
- Bots and mixed bot/player sessions.
- Player reconnections.
- Frequent weapon, class or character changes.
- Long sessions that can expose timers, counters or data being reused incorrectly.
- Testing with different difficulties as both the map and scripts behaves differently.

Stop and document the test immediately if it produces an error, an orphaned entity, duplicate behavior, a freeze or excessive memory growth.

### Bug report checklist

A bug report should include:

- A short description and the affected system.
- Exact reproduction steps.
- The expected result.
- The observed result.
- Commit or release version.
- Debug/release status.
- Map, difficulty and Hellbound state.
- Server type and number of players/bots.
- Relevant JSON configuration.
- Relevant log lines or the complete `bts_rc.log`.
- Screenshots or a video for HUD, positioning or visual problems.

### Final testing checklist

```text
- [ ] Debug build tested.
- [ ] Release-like build tested.
- [ ] Map restarted after configuration changes.
- [ ] Test chamber behavior verified.
- [ ] Player and bot behavior verified.
- [ ] Multiplayer or reconnection behavior verified.
- [ ] JSON reload/update behavior verified.
- [ ] Server and client console checked.
- [ ] bts_rc.log checked.
- [ ] No duplicate, orphaned or unexpected entities.
- [ ] No test-only HUD or debug information remains.
- [ ] Temporary configuration restored.
```
