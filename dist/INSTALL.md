# Quick Installation

## 1. Build the .miz

Run the pack script:

```powershell
# Option A: Double-click pack_miz.ps1 in File Explorer
# Option B: From PowerShell:
powershell -ExecutionPolicy Bypass -File pack_miz.ps1
```

This creates `mission.miz` in the `dist/` folder.

## 2. Copy to DCS

Copy `mission.miz` to your DCS missions folder:

```
Single Player: C:\Users\<yourname>\Saved Games\DCS\Missions\
Server:        <your-server-mission-directory>
```

## 3. Load in DCS

1. Launch DCS World
2. Go to **Missions** → **Single Player** (or server dashboard)
3. Select `mission.miz` and start the mission
4. Wait ~15 seconds for scripts to initialize

## 4. Access Debug Tools

Press **F10** → **Radio Menu** → **Debug Tools** → **Dynamic Frontline**

## Verify It's Working

Check your DCS log (`Saved Games\DCS\Logs\dcs.log`) for:

```
[ADC] AMDC_V0.6.3.lua loaded successfully
[ADC] DebugTools.lua loaded successfully
[ADC] DynamicFrontline.lua loaded successfully
```

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Scripts don't load | Make sure `pack_miz.ps1` was run to create mission.miz |
| F10 menu doesn't appear | Wait 15-20 seconds after mission start |
| Border not drawing | Use F10 → Debug Tools → Dynamic Frontline → Show Border Now |
| Server lag | Use F10 → Debug Tools → Dynamic Frontline → Toggle Optimization |

## Requirements

- DCS World 2.9+ (Syria map)
- MOOSE framework (included in your mission)
- No DCS desanitization required