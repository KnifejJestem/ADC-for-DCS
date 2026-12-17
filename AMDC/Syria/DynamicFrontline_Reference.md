# ADC Dynamic Frontline System Reference

## Overview

The Dynamic Frontline System automatically:
1. **Draws a dynamic border** between BLUE and RED zones on the F10 map
2. **Deploys defensive troops** along that border
3. **Generates CAS missions** to support the frontline
4. **Optimizes performance** by despawning distant units

## Configuration

Edit `DYNAMIC_FRONTLINE_CONFIG` at the top of `DynamicFrontline.lua`:

```lua
DYNAMIC_FRONTLINE_CONFIG = {
  -- Border Drawing
  enabled = true,
  updateInterval = 30,           -- Border refresh rate (seconds)
  borderLineWidth = 3,
  borderAlpha = 0.8,
  showMarkers = true,
  markerDuration = 60,
  
  -- Troop Deployment
  deployTroops = true,
  troopSpacing = 3000,           -- Meters between troop groups
  troopTypes = {
    blue = { armor = {...}, infantry = {...}, aa = {...} },
    red = { armor = {...}, infantry = {...}, aa = {...} }
  },
  troopComposition = { armor = 0.4, infantry = 0.4, aa = 0.2 },
  maxTroopsPerSide = 50,
  troopRespawnDelay = 600,       -- Seconds before replacing lost troops
  
  -- Optimization
  optimization = {
    enabled = true,
    maxActiveGroups = 150,
    despawnDistance = 50000,     -- Despawn beyond this from players
    despawnCheckInterval = 120,
    spawnBatchSize = 5,
    spawnBatchDelay = 10,
    priorityRadius = 30000,      -- Always spawn within this of players
  },
  
  -- CAS Missions
  casMissions = {
    enabled = true,
    checkInterval = 180,
    maxActiveCAS = 8,
    casTypes = { blue = {...}, red = {...} },
    casTemplates = { blue = "cas_blue_template", red = "cas_red_template" },
  },
  
  debug = false,
  traceLevel = 2,
}
```

## F10 Radio Menu

Access via **F10 → Debug Tools → Dynamic Frontline**:

```
Dynamic Frontline
├── Show Border Now          -- Redraw border immediately
├── Deploy Border Troops     -- Manually trigger troop deployment
├── Launch CAS Support       -- Spawn CAS flights
├── Show Status              -- Print current status to log
├── Clear All Markers        -- Remove border lines from map
├── Toggle Optimization      -- Enable/disable optimization
└── Force Cleanup            -- Despawn farthest groups
```

## Direct Function Calls

```lua
-- Border
DynamicFrontline.CalculateBorder()        -- Returns border segments
DynamicFrontline.DrawBorder(segments)     -- Draw on map
DynamicFrontline.TrackZoneOwnership()     -- Detect ownership changes

-- Troops
DynamicFrontline.DeployBorderTroops(segments)
DynamicFrontline.ManageTroops()           -- Despawn/respawn management
DynamicFrontline.DespawnFarthestGroups(count)

-- CAS
DynamicFrontline.GenerateCASMissions(segments)
DynamicFrontline.ManageCASMissions()

-- Optimization
DynamicFrontline.OptimizeMissionStart()   -- Run at mission start
```

## How It Works

### Border Calculation
1. Scans all OPSZONEs for adjacent pairs with different owners
2. Creates line segments at midpoints between enemy zones
3. Draws purple lines on F10 map with labels

### Troop Deployment
1. Calculates spawn points along border segments
2. Spawns mixed composition (40% armor, 40% infantry, 20% AA)
3. Assigns ON_GUARD tasks at border positions
4. Respawns destroyed groups after 10 minutes

### CAS Missions
1. Periodically checks border segments
2. Spawns CAS flights from friendly airbases
3. Assigns CAS tasks targeting enemy units near border
4. Limits concurrent missions per side

### Optimization
**At Mission Start:**
- Despawns all non-essential ground groups (keeps templates, CTLD, players)

**During Mission:**
- Despawns groups >50km from any player
- Maintains max 150 total active groups
- Batch spawns (5 groups per 10 seconds)
- Priority spawns within 30km of players

## CAS Templates Required

Add these to your mission (or use existing groups as templates):

```lua
-- In mission editor, create late-activated groups:
-- cas_blue_template  (e.g., A-10C flight)
-- cas_red_template   (e.g., Su-25T flight)
```

## Integration with Existing Mission

The system uses your existing:
- `Opszones` table for zone tracking
- `TriggerCounterAttack` function for AI response
- Template groups: `capture_b_tank`, `capture_r_tank`, `infantry_template`, etc.
- CTLD for cargo operations

## Logging

Filter DCS log for:
```
[FRONTLINE]  -- All frontline messages
[INFO]       -- traceLevel >= 3
[WARN]       -- traceLevel >= 2
[ERROR]      -- traceLevel >= 1
```

## Disable/Modify

```lua
-- In DynamicFrontline.lua:
DYNAMIC_FRONTLINE_CONFIG.enabled = false

-- Or disable specific features:
DYNAMIC_FRONTLINE_CONFIG.deployTroops = false
DYNAMIC_FRONTLINE_CONFIG.casMissions.enabled = false
DYNAMIC_FRONTLINE_CONFIG.optimization.enabled = false
```

## Performance Tips

1. **Reduce troop density**: Increase `troopSpacing` (default 3000m)
2. **Limit max troops**: Lower `maxTroopsPerSide` (default 50)
3. **Adjust despawn distance**: Reduce `despawnDistance` for more aggressive cleanup
4. **Disable CAS**: Set `casMissions.enabled = false` if not needed
5. **Increase update interval**: Set `updateInterval = 60` for less frequent updates

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Border not drawing | Check `showMarkers = true`, verify OPSZONEs exist |
| Troops not spawning | Verify template names in `troopTypes`, check `deployTroops = true` |
| CAS not working | Create `cas_blue_template`/`cas_red_template` late-activated groups |
| Server lag | Enable optimization, reduce `maxActiveGroups`, increase `despawnDistance` |
| Too many units | Lower `maxTroopsPerSide`, increase `troopSpacing` |

## API Reference

```lua
-- Main functions
DynamicFrontline.Start()                    -- Initialize system
DynamicFrontline.Update()                   -- Manual update
DynamicFrontline.CalculateBorder()          -- Get border segments
DynamicFrontline.DrawBorder(segments)       -- Draw on F10 map

-- Troop management
DynamicFrontline.DeployBorderTroops(segments)
DynamicFrontline.ManageTroops()
DynamicFrontline.SpawnTroopGroup(side, spawnPoint)
DynamicFrontline.DespawnFarthestGroups(count)

-- CAS
DynamicFrontline.GenerateCASMissions(segments)
DynamicFrontline.ManageCASMissions()

-- Optimization
DynamicFrontline.OptimizeMissionStart()

-- Config access
DYNAMIC_FRONTLINE_CONFIG.enabled = true/false
DYNAMIC_FRONTLINE_CONFIG.optimization.enabled = true/false
```