# ADC Mission - Debug Tools & Dynamic Frontline System

A complete, ready-to-deploy DCS mission enhancement package for the ADC-for-DCS Syria mission.

## What's Included

| File | Purpose |
|------|---------|
| `mission.miz` | Ready-to-load DCS mission (create by running `pack_miz.ps1`) |
| `l10n/DEFAULT/init.lua` | Mission entry point - auto-loads all scripts (inside .miz) |
| `l10n/DEFAULT/AMDC_V0.6.3.lua` | Main mission logic (OPSZONEs, Ctld, zones) |
| `l10n/DEFAULT/scripts/DebugTools.lua` | Debug menu, zone testing, cargo tools, player tools |
| `l10n/DEFAULT/scripts/DynamicFrontline.lua` | Dynamic border drawing, troop deployment, CAS missions, optimization |
| `pack_miz.ps1` | PowerShell script to build mission.miz from source files |

## Features

### Debug Tools (F10 → Debug Tools)
- **Zone Tools**: List all zones, capture zones to BLUE/RED, show zone markers, show frontline, show border zones
- **Cargo/CTLD Tools**: Show cargo status, spawn cargo/crates at player, enable all zones for CTLD
- **AI/Mission Tools**: List active missions, trigger counter-attacks, spawn test groups
- **Player Tools**: Player info, teleport to zone
- **Utilities**: Print mission time, all groups, all units

### Dynamic Frontline System
- **Dynamic Border**: Purple lines on F10 map between enemy zones, auto-updates every 30s
- **Troop Deployment**: Defensive units (armor, infantry, AA) spawn along frontline, auto-respawn when destroyed
- **CAS Missions**: CAS flights launch to support border zones, up to 8 per side
- **Server Optimization**: Despawns distant units, batch spawning, max 150 active groups

## Installation (3 Steps)

### Step 1: Build the .miz
Run `pack_miz.ps1` (PowerShell) to create `mission.miz` from the source files.

### Step 2: Copy to DCS
Copy `mission.miz` to your DCS missions folder:
- **Single player**: `C:\Users\<you>\Saved Games\DCS\Missions\`
- **Server**: Your server's mission directory

### Step 3: Load & Play
Load `mission.miz` in DCS server dashboard or mission editor. The system auto-initializes after ~15 seconds.

Access via **F10 Radio Menu -> Debug Tools -> Dynamic Frontline**.

## No Desanitization Required

This package uses only DCS-provided Lua functions (`loadfile`, `TIMER`, `SET_GROUP`, `SET_UNIT`, etc.). No `lfs`, `io`, or `os` modules are used, so **no DCS desanitization is needed**.

## File Structure (inside .miz)

```
mission.miz
├── l10n/
│   └── DEFAULT/
│       ├── init.lua              (entry point - loads everything)
│       ├── AMDC_V0.6.3.lua       (main mission logic)
│       └── scripts/
│           ├── DebugTools.lua    (debug menu & testing)
│           └── DynamicFrontline.lua  (border, troops, CAS, optimization)
```

## Troubleshooting

Check your DCS log (`Saved Games\DCS\Logs\dcs.log`) for messages prefixed with:
- `[ADC]` - Initialization status
- `[DEBUG]` - Debug tools output
- `[FRONTLINE]` - Frontline system output

If scripts don't load, verify the .miz contains the `l10n/DEFAULT/` folder with all files.