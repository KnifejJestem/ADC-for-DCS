# ADC Mission Debug Tools Reference

## Quick Start

The debug tools are automatically loaded via `init.lua` (10 seconds after mission start).

Access via **F10 Radio Menu → Debug Tools**

## Menu Structure

```
Debug Tools
├── Zone Tools
│   ├── List All Zones
│   ├── Show Zone Markers (F10 map)
│   ├── Refresh Ownership
│   ├── Show Frontline
│   ├── Show Border Zones
│   └── Capture Zone → [zone name] → Capture to BLUE/RED / Show Status
├── Cargo/CTLD Tools
│   ├── Show Cargo Status
│   ├── Enable All Zones for CTLD
│   ├── Spawn Capture Squad at Me
│   ├── Spawn Crate at Me
│   └── Spawn Specific Cargo → [cargo types]
├── AI / Mission Tools
│   ├── List Active Missions
│   ├── Trigger Counter-Attack → [zone name]
│   └── Spawn Test Group → [templates] → BLUE/RED
├── Player Tools
│   ├── My Info
│   └── Teleport to Zone → [zone name]
└── Utilities
    ├── Print Mission Time
    ├── Print All Groups
    └── Print All Units
```

## Direct Function Calls (via mission script or console)

### Zone Debugging
```lua
DebugTools.Zones.ListAllZones()                    -- List all zones with owners
DebugTools.Zones.GetZoneStatus("zone_name")        -- Detailed zone info
DebugTools.Zones.CaptureZone("zone_name", coalition.side.BLUE)  -- Force capture
DebugTools.Zones.ShowZoneMarkers()                  -- Show markers on F10 map
DebugTools.Zones.RefreshZoneOwnership()             -- Refresh friendly/enemy lists
```

### Cargo/CTLD Debugging
```lua
DebugTools.Cargo.ShowCargoStatus()                  -- Full cargo status
DebugTools.Cargo.ListCargoTypes()                   -- List available cargo types
DebugTools.Cargo.EnableAllZones()                   -- Enable CTLD on all OPSZONEs
DebugTools.Cargo.SpawnCargoAtPlayer("PilotName", "Capture Squad")  -- Spawn cargo group
DebugTools.Cargo.SpawnCrateAtPlayer("PilotName", "Capture Squad")  -- Spawn crate
```

### Frontline/Border Debugging
```lua
DebugTools.Frontline.ShowFrontline()                -- Show frontline markers
DebugTools.Frontline.GetBorderZones()               -- Find zones near enemy
```

### AI/Mission Debugging
```lua
DebugTools.AI.ListActiveMissions()                  -- List all active OPSZONE missions
DebugTools.AI.TriggerCounterAttack("zone_name")     -- Trigger CA from zone
DebugTools.AI.SpawnTestGroup("template_name", "spawn_zone", coalition.side.BLUE)
```

### Player Debugging
```lua
DebugTools.Player.GetPlayerInfo("PilotName")        -- Player unit details
DebugTools.Player.TeleportToZone("PilotName", "zone_name")  -- Teleport player
```

## Configuration

Edit `DEBUG_CONFIG` at top of `DebugTools.lua`:

```lua
DEBUG_CONFIG = {
  enabled = true,              -- Master toggle
  traceLevel = 2,              -- 0=off, 1=error, 2=warn, 3=info, 4=debug
  showMarkers = true,          -- Draw markers on F10 map
  showMarkersDuration = 300,   -- Marker lifetime (seconds)
  radioMenuName = "Debug Tools", -- F10 menu name
  allowAllCoalitions = true,   -- Both sides can use menu
}
```

## Common Testing Scenarios

### Test Zone Capture
1. F10 → Debug Tools → Zone Tools → Capture Zone → rene → Capture to BLUE
2. Watch counter-attack trigger (check `TriggerCounterAttack` function)
3. Verify zone ownership changes in Zone Tools → List All Zones

### Test Cargo Operations
1. F10 → Debug Tools → Cargo/CTLD Tools → Enable All Zones for CTLD
2. Fly Chinook (CH-47) to a zone
3. Use F10 → Cargo/CTLD Tools → Spawn Crate at Me
4. Test loading/unloading

### Test Frontline Changes
1. F10 → Debug Tools → Zone Tools → Show Frontline
2. Capture a zone (Zone Tools → Capture Zone)
3. Run Show Frontline again to see border shift
4. Use Show Border Zones to find adjacent enemy zones

### Test AI Behavior
1. F10 → Debug Tools → AI Tools → List Active Missions
2. Trigger Counter-Attack on a zone
3. Watch mission list for new CAPTUREZONE missions

## Logging

All debug output goes to DCS log (`Saved Games/DCS.log` or `Saved Games/DCS.openbeta.log`)

Filter with:
```
[DEBUG]  -- traceLevel >= 4
[INFO]   -- traceLevel >= 3
[WARN]   -- traceLevel >= 2
[ERROR]  -- traceLevel >= 1
```

## Disable Debug Tools

Set in `DebugTools.lua`:
```lua
DEBUG_CONFIG.enabled = false
```

Or comment out the load line in `init.lua`:
```lua
-- assert(loadfile(amdcdir .. "DebugTools.lua"))()
```