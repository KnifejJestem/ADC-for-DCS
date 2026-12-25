--[[
  ADC Mission Debug Tools
  
  Provides debugging capabilities for testing:
  - Zone capturing (OPSZONE)
  - Cargo operations (CTLD)
  - Frontline/border changes
  - Mission state inspection
  - AI behavior testing
  
  Usage: Load this file in your mission init.lua after MOOSE loads:
  assert(loadfile("DebugTools.lua"))()
  
  Then use radio menu (F10 > Debug Tools) or call functions directly.
--]]

-- ============================================================
-- CONFIGURATION
-- ============================================================

DEBUG_CONFIG = {
  enabled = true,
  traceLevel = 2,          -- 0=off, 1=errors, 2=warnings, 3=info, 4=debug
  showMarkers = true,      -- Show zone markers on F10 map
  showMarkersDuration = 300, -- seconds
  radioMenuName = "Debug Tools",
  allowAllCoalitions = true, -- true = both sides can use debug menu
}

-- ============================================================
-- UTILITY FUNCTIONS
-- ============================================================

local function dprint(level, msg, ...)
  if DEBUG_CONFIG.enabled and level <= DEBUG_CONFIG.traceLevel then
    local prefix = "[DEBUG] "
    if level == 1 then prefix = "[ERROR] "
    elseif level == 2 then prefix = "[WARN] "
    elseif level == 3 then prefix = "[INFO] "
    elseif level == 4 then prefix = "[DEBUG] " end
    env.info(prefix .. string.format(msg, ...))
  end
end

local function getPlayerUnit(playerName)
  if not playerName then return nil end
  local unit = UNIT:FindByName(playerName)
  return unit
end

local function getPlayerGroup(playerName)
  local unit = getPlayerUnit(playerName)
  return unit and unit:GetGroup() or nil
end

local function getPlayerCoalition(playerName)
  local group = getPlayerGroup(playerName)
  return group and group:GetCoalition() or nil
end

-- ============================================================
-- ZONE DEBUGGING
-- ============================================================

DebugZones = {}

function DebugZones.ListAllZones()
  dprint(3, "=== ALL ZONES ===")
  local zones = {
    {name = "OPSZONEs", list = Opszones or {}},
    {name = "Friendly", list = Friendlyzones or {}},
    {name = "Enemy", list = Enemyzones or {}},
    {name = "SAM", list = Samzones or {}},
  }
  
  for _, cat in ipairs(zones) do
    dprint(3, "--- %s (%d) ---", cat.name, #cat.list)
    for i, zone in ipairs(cat.list) do
      local owner = zone.GetOwner and zone:GetOwner() or "N/A"
      local ownerStr = owner == coalition.side.BLUE and "BLUE" or (owner == coalition.side.RED and "RED" or "NEUTRAL")
      local coord = zone.GetCoordinate and zone:GetCoordinate() or nil
      local pos = coord and string.format("%.0f, %.0f", coord.x, coord.z) or "?"
      dprint(3, "  %d. %s | Owner: %s | Pos: %s", i, zone:GetName(), ownerStr, pos)
    end
  end
end

function DebugZones.GetZoneStatus(zoneName)
  local zone = ZONE:FindByName(zoneName)
  if not zone then
    dprint(1, "Zone not found: %s", zoneName)
    return nil
  end
  
  local owner = zone.GetOwner and zone:GetOwner() or "N/A"
  local ownerStr = owner == coalition.side.BLUE and "BLUE" or (owner == coalition.side.RED and "RED" or "NEUTRAL")
  local coord = zone:GetCoordinate()
  
  dprint(3, "=== ZONE STATUS: %s ===", zoneName)
  dprint(3, "  Owner: %s", ownerStr)
  dprint(3, "  Position: %.0f, %.0f", coord.x, coord.z)
  dprint(3, "  Type: %s", zone.ClassName or "ZONE")
  
  -- If OPSZONE, get more details
  if zone.ClassName == "OPSZONE" or zone.opsZone then
    local opsZone = zone.opsZone or zone
    dprint(3, "  OPSZONE Level: %s", opsZone.level or "N/A")
    dprint(3, "  OPSZONE Missions: %s", opsZone.missions and #opsZone.missions or "N/A")
    if opsZone.airbase then
      dprint(3, "  Airbase: %s", opsZone.airbase:GetName())
    end
  end
  
  return zone
end

function DebugZones.CaptureZone(zoneName, coalitionSide)
  coalitionSide = coalitionSide or coalition.side.BLUE
  local zone = ZONE:FindByName(zoneName)
  if not zone then
    dprint(1, "Zone not found: %s", zoneName)
    return false
  end
  
  if zone.ClassName == "OPSZONE" or zone.opsZone then
    local opsZone = zone.opsZone or zone
    local currentOwner = opsZone:GetOwner()
    if currentOwner == coalitionSide then
      dprint(2, "Zone %s already owned by %s", zoneName, coalitionSide == coalition.side.BLUE and "BLUE" or "RED")
      return false
    end
    
    dprint(3, "Forcing capture of %s to %s", zoneName, coalitionSide == coalition.side.BLUE and "BLUE" or "RED")
    
    -- Trigger the capture event
    if opsZone.OnAfterCaptured then
      opsZone:OnAfterCaptured("Debug", "Captured", "Captured", coalitionSide)
    end
    
    -- Also set owner directly if possible
    if opsZone.SetOwner then
      opsZone:SetOwner(coalitionSide)
    end
    
    dprint(3, "Zone %s captured!", zoneName)
    return true
  else
    dprint(2, "Zone %s is not an OPSZONE", zoneName)
    return false
  end
end

function DebugZones.ShowZoneMarkers()
  if not DEBUG_CONFIG.showMarkers then return end
  
  local zonesToMark = {}
  if Opszones then
    for _, z in ipairs(Opszones) do table.insert(zonesToMark, z) end
  end
  if Friendlyzones then
    for _, z in ipairs(Friendlyzones) do table.insert(zonesToMark, z) end
  end
  if Enemyzones then
    for _, z in ipairs(Enemyzones) do table.insert(zonesToMark, z) end
  end
  
  for _, zone in ipairs(zonesToMark) do
    local coord = zone:GetCoordinate()
    local owner = zone:GetOwner()
    local color = owner == coalition.side.BLUE and {0, 0, 1, 1} or 
                  owner == coalition.side.RED and {1, 0, 0, 1} or {1, 1, 0, 1}
    local fillColor = owner == coalition.side.BLUE and {0, 0, 1, 0.3} or 
                      owner == coalition.side.RED and {1, 0, 0, 0.3} or {1, 1, 0, 0.3}
    
    local radius = zone.GetRadius and zone:GetRadius() or 5000
    
    trigger.action.circleToAll(-1, 1, coord:GetVec3(), radius, color, fillColor, 1, true, zone:GetName() .. "_debug")
    trigger.action.textToAll(-1, 2, coord:GetVec3(), color, fillColor, 20, true, zone:GetName() .. " [" .. (owner == coalition.side.BLUE and "B" or owner == coalition.side.RED and "R" or "N") .. "]")
  end
  
  dprint(3, "Zone markers displayed for %d seconds", DEBUG_CONFIG.showMarkersDuration)
  
  -- Remove markers after duration
  TIMER:New(function()
    for _, zone in ipairs(zonesToMark) do
      trigger.action.removeMark(-1, zone:GetName() .. "_debug")
      trigger.action.removeMark(-1, zone:GetName() .. "_text")
    end
  end):Start(DEBUG_CONFIG.showMarkersDuration)
end

function DebugZones.RefreshZoneOwnership()
  dprint(3, "Refreshing zone ownership...")
  if Opszones then
    GetFriendlyZones(Opszones)
    GetEnemyZones(Opszones)
  end
  dprint(3, "Friendly: %d, Enemy: %d", #Friendlyzones, #Enemyzones)
end

-- ============================================================
-- CARGO DEBUGGING (CTLD)
-- ============================================================

DebugCargo = {}

function DebugCargo.ListCargoTypes()
  if not Ctld then
    dprint(1, "CTLD not initialized")
    return
  end
  
  dprint(3, "=== CTLD CARGO TYPES ===")
  dprint(3, "CTLD Object: %s", tostring(Ctld))
  dprint(3, "Coalition: %s", Ctld.coalition == coalition.side.BLUE and "BLUE" or "RED")
  
  -- List cargo types if available
  if Ctld.cargoTypes then
    for name, cargo in pairs(Ctld.cargoTypes) do
      dprint(3, "  Cargo: %s | Weight: %s | Type: %s", name, cargo.weight or "N/A", cargo.type or "N/A")
    end
  end
  
  -- List crates if available
  if Ctld.crates then
    dprint(3, "Active Crates: %d", #Ctld.crates)
    for i, crate in ipairs(Ctld.crates) do
      dprint(3, "  %d. %s | Pos: %.0f,%.0f | Cargo: %s", i, crate:GetName(), crate:GetCoordinate().x, crate:GetCoordinate().z, crate.cargo and crate.cargo.Name or "N/A")
    end
  end
end

function DebugCargo.SpawnCargoAtPlayer(playerName, cargoName)
  cargoName = cargoName or "Capture Squad"
  local group = getPlayerGroup(playerName)
  if not group then
    dprint(1, "Player group not found")
    return false
  end
  
  local coord = group:GetCoordinate()
  local spawnCoord = coord:GetRandomCoordinateInRadius(100, 50)
  
  if Ctld and Ctld.cargoTypes and Ctld.cargoTypes[cargoName] then
    local cargo = Ctld.cargoTypes[cargoName]
    local newCargo = CARGO_GROUP:New(cargoName, group, cargo.template, cargo.weight or 1000)
    newCargo:Spawn(spawnCoord)
    dprint(3, "Spawned cargo '%s' at player position", cargoName)
    return true
  else
    dprint(1, "Cargo type '%s' not found in CTLD", cargoName)
    return false
  end
end

function DebugCargo.SpawnCrateAtPlayer(playerName, cargoName)
  cargoName = cargoName or "Capture Squad"
  local group = getPlayerGroup(playerName)
  if not group then
    dprint(1, "Player group not found")
    return false
  end
  
  local coord = group:GetCoordinate()
  local spawnCoord = coord:GetRandomCoordinateInRadius(50, 20)
  
  if Ctld and Ctld.SpawnCrate then
    Ctld:SpawnCrate(spawnCoord, cargoName)
    dprint(3, "Spawned crate '%s' at player position", cargoName)
    return true
  else
    dprint(1, "CTLD SpawnCrate not available or cargo '%s' not found", cargoName)
    return false
  end
end

function DebugCargo.EnableAllZones()
  if not Ctld then
    dprint(1, "CTLD not initialized")
    return
  end
  
  -- Enable all zones for loading/unloading
  for _, zone in pairs(Opszones or {}) do
    if zone.GetName then
      pcall(function()
        Ctld:AddCTLDZone(zone:GetName(), CTLD.CargoZoneType.LOAD, nil, true, false)
        Ctld:ActivateZone(zone:GetName(), CTLD.CargoZoneType.LOAD)
        Ctld:AddCTLDZone(zone:GetName(), CTLD.CargoZoneType.UNLOAD, nil, true, false)
        Ctld:ActivateZone(zone:GetName(), CTLD.CargoZoneType.UNLOAD)
      end)
    end
  end
  
  dprint(3, "All OPSZONEs enabled for CTLD load/unload")
end

function DebugCargo.ShowCargoStatus()
  DebugCargo.ListCargoTypes()
  
  -- Show active crates
  if Ctld and Ctld.crates then
    dprint(3, "=== ACTIVE CRATES (%d) ===", #Ctld.crates)
    for i, crate in ipairs(Ctld.crates) do
      local coord = crate:GetCoordinate()
      dprint(3, "  %d. %s at %.0f,%.0f | Cargo: %s", i, crate:GetName(), coord.x, coord.z, crate.cargo and crate.cargo.Name or "N/A")
    end
  end
  
  -- Show loaded cargo
  if Ctld and Ctld.loadedCargo then
    dprint(3, "=== LOADED CARGO ===")
    for unitName, cargo in pairs(Ctld.loadedCargo) do
      dprint(3, "  Unit: %s | Cargo: %s", unitName, cargo.Name)
    end
  end
end

-- ============================================================
-- FRONTLINE/BORDER DEBUGGING
-- ============================================================

DebugFrontline = {}

function DebugFrontline.ShowFrontline()
  dprint(3, "=== FRONTLINE STATUS ===")
  
  if not Opszones then
    dprint(2, "No OPSZONEs defined")
    return
  end
  
  local blueZones = {}
  local redZones = {}
  local neutralZones = {}
  
  for _, zone in ipairs(Opszones) do
    local owner = zone:GetOwner()
    local name = zone:GetName()
    local coord = zone:GetCoordinate()
    
    if owner == coalition.side.BLUE then
      table.insert(blueZones, {name = name, coord = coord})
    elseif owner == coalition.side.RED then
      table.insert(redZones, {name = name, coord = coord})
    else
      table.insert(neutralZones, {name = name, coord = coord})
    end
  end
  
  dprint(3, "BLUE Zones (%d):", #blueZones)
  for _, z in ipairs(blueZones) do
    dprint(3, "  %s (%.0f, %.0f)", z.name, z.coord.x, z.coord.z)
  end
  
  dprint(3, "RED Zones (%d):", #redZones)
  for _, z in ipairs(redZones) do
    dprint(3, "  %s (%.0f, %.0f)", z.name, z.coord.x, z.coord.z)
  end
  
  dprint(3, "NEUTRAL Zones (%d):", #neutralZones)
  for _, z in ipairs(neutralZones) do
    dprint(3, "  %s (%.0f, %.0f)", z.name, z.coord.x, z.coord.z)
  end
  
  -- Draw frontline markers
  if DEBUG_CONFIG.showMarkers then
    -- Blue zones - blue circles
    for _, z in ipairs(blueZones) do
      trigger.action.circleToAll(-1, 1000 + _, z.coord:GetVec3(), 3000, {0, 0, 1, 1}, {0, 0, 1, 0.2}, 1, true, "FL_B_" .. z.name)
    end
    -- Red zones - red circles
    for _, z in ipairs(redZones) do
      trigger.action.circleToAll(-1, 2000 + _, z.coord:GetVec3(), 3000, {1, 0, 0, 1}, {1, 0, 0, 0.2}, 1, true, "FL_R_" .. z.name)
    end
    -- Neutral - yellow
    for _, z in ipairs(neutralZones) do
      trigger.action.circleToAll(-1, 3000 + _, z.coord:GetVec3(), 3000, {1, 1, 0, 1}, {1, 1, 0, 0.2}, 1, true, "FL_N_" .. z.name)
    end
    
    dprint(3, "Frontline markers displayed")
    
    TIMER:New(function()
      for _, z in ipairs(blueZones) do trigger.action.removeMark(-1, "FL_B_" .. z.name) end
      for _, z in ipairs(redZones) do trigger.action.removeMark(-1, "FL_R_" .. z.name) end
      for _, z in ipairs(neutralZones) do trigger.action.removeMark(-1, "FL_N_" .. z.name) end
    end):Start(DEBUG_CONFIG.showMarkersDuration)
  end
end

function DebugFrontline.GetBorderZones()
  dprint(3, "=== BORDER ZONES (adjacent to enemy) ===")
  
  if not Opszones then return end
  
  for _, zone in ipairs(Opszones) do
    local owner = zone:GetOwner()
    if owner == coalition.side.BLUE or owner == coalition.side.RED then
      local enemySide = owner == coalition.side.BLUE and coalition.side.RED or coalition.side.BLUE
      local isBorder = false
      local adjacentEnemy = {}
      
      for _, otherZone in ipairs(Opszones) do
        if otherZone:GetOwner() == enemySide then
          local dist = zone:GetCoordinate():Get2DDistance(otherZone:GetCoordinate())
          if dist < 15000 then -- 15km threshold
            isBorder = true
            table.insert(adjacentEnemy, {name = otherZone:GetName(), dist = math.floor(dist/1000)})
          end
        end
      end
      
      if isBorder then
        dprint(3, "%s (%s) borders: ", zone:GetName(), owner == coalition.side.BLUE and "BLUE" or "RED")
        for _, adj in ipairs(adjacentEnemy) do
          dprint(3, "  - %s (%d km)", adj.name, adj.dist)
        end
      end
    end
  end
end

-- ============================================================
-- AI / MISSION DEBUGGING
-- ============================================================

DebugAI = {}

function DebugAI.ListActiveMissions()
  dprint(3, "=== ACTIVE MISSIONS ===")
  
  if Opszones then
    for _, zone in ipairs(Opszones) do
      if zone.missions then
        for _, mission in ipairs(zone.missions) do
          if mission:IsAlive() then
            local task = mission:GetTask() or "N/A"
            local target = mission:GetTargetZone() and mission:GetTargetZone():GetName() or "N/A"
            dprint(3, "  %s | Task: %s | Target: %s", mission:GetName(), task, target)
          end
        end
      end
    end
  end
end

function DebugAI.SpawnTestGroup(templateName, spawnZoneName, coalitionSide)
  coalitionSide = coalitionSide or coalition.side.BLUE
  
  local template = GROUP:FindByName(templateName)
  if not template then
    dprint(1, "Template group not found: %s", templateName)
    return false
  end
  
  local spawnZone = ZONE:FindByName(spawnZoneName)
  if not spawnZone then
    dprint(1, "Spawn zone not found: %s", spawnZoneName)
    return false
  end
  
  local spawn = SPAWN:NewWithAlias(templateName, "Debug_" .. templateName)
    :InitCoalition(coalitionSide)
    :InitValidateAndRepositionGroundUnits(true)
    :SpawnFromPointVec3(spawnZone:GetPointVec3())
  
  dprint(3, "Spawned test group: %s at %s", templateName, spawnZoneName)
  return spawn
end

function DebugAI.TriggerCounterAttack(zoneName)
  local zone = ZONE:FindByName(zoneName)
  local opsZone = nil
  
  -- Find the OPSZONE for this zone
  if Opszones then
    for _, oz in ipairs(Opszones) do
      if oz.zone and oz.zone:GetName() == zoneName then
        opsZone = oz
        break
      elseif oz:GetName() == zoneName then
        opsZone = oz
        break
      end
    end
  end
  
  if opsZone and TriggerCounterAttack then
    local owner = opsZone:GetOwner()
    TriggerCounterAttack(zone, opsZone, zoneName, owner)
    dprint(3, "Triggered counter-attack from %s", zoneName)
    return true
  else
    dprint(1, "Could not find OPSZONE or TriggerCounterAttack function")
    return false
  end
end

-- ============================================================
-- PLAYER / UNIT DEBUGGING
-- ============================================================

DebugPlayer = {}

function DebugPlayer.GetPlayerInfo(playerName)
  local unit = getPlayerUnit(playerName)
  local group = getPlayerGroup(playerName)
  
  if not unit then
    dprint(1, "Player unit not found: %s", playerName)
    return nil
  end
  
  local coord = unit:GetCoordinate()
  local velocity = unit:GetVelocityVec3()
  local speed = math.sqrt(velocity.x^2 + velocity.y^2 + velocity.z^2) * 3.6 -- km/h
  
  dprint(3, "=== PLAYER INFO: %s ===", playerName)
  dprint(3, "  Unit: %s | Group: %s", unit:GetName(), group:GetName())
  dprint(3, "  Coalition: %s", unit:GetCoalition() == coalition.side.BLUE and "BLUE" or "RED")
  dprint(3, "  Type: %s", unit:GetTypeName())
  dprint(3, "  Position: %.0f, %.0f, %.0f", coord.x, coord.y, coord.z)
  dprint(3, "  Speed: %.1f km/h", speed)
  dprint(3, "  Heading: %.0f deg", unit:GetHeading() * 180 / math.pi)
  dprint(3, "  Altitude: %.0f m", coord.y)
  dprint(3, "  Fuel: %.1f%%", unit:GetFuel() * 100)
  
  if unit:GetLife() > 0 then
    dprint(3, "  Health: %.1f%%", unit:GetLife() / unit:GetLife0() * 100)
  end
  
  return unit
end

function DebugPlayer.TeleportToZone(playerName, zoneName)
  local unit = getPlayerUnit(playerName)
  local zone = ZONE:FindByName(zoneName)
  
  if not unit or not zone then
    dprint(1, "Player or zone not found")
    return false
  end
  
  local coord = zone:GetRandomPointVec3()
  coord.y = coord.y + 100 -- 100m above ground
  
  unit:SetCoordinate(coord)
  dprint(3, "Teleported %s to %s", playerName, zoneName)
  return true
end

-- ============================================================
-- RADIO MENU SYSTEM
-- ============================================================

local function buildRadioMenu()
  if not DEBUG_CONFIG.enabled then return end
  
  local function addSubMenu(parent, name)
    return missionCommands.addSubMenu(name, parent)
  end
  
  local function addCommand(parent, name, func, ...)
    return missionCommands.addCommand(name, parent, func, ...)
  end
  
  local rootMenu = missionCommands.addSubMenu(DEBUG_CONFIG.radioMenuName)
  
  -- Zone Tools
  local zoneMenu = addSubMenu(rootMenu, "Zone Tools")
  addCommand(zoneMenu, "List All Zones", DebugZones.ListAllZones)
  addCommand(zoneMenu, "Show Zone Markers", DebugZones.ShowZoneMarkers)
  addCommand(zoneMenu, "Refresh Ownership", DebugZones.RefreshZoneOwnership)
  addCommand(zoneMenu, "Show Frontline", DebugFrontline.ShowFrontline)
  addCommand(zoneMenu, "Show Border Zones", DebugFrontline.GetBorderZones)
  
  -- Zone Capture (sub-menu per zone)
  local captureMenu = addSubMenu(zoneMenu, "Capture Zone ->")
  if Opszones then
    for _, zone in ipairs(Opszones) do
      local zName = zone:GetName()
      local zMenu = addSubMenu(captureMenu, zName)
      addCommand(zMenu, "Capture to BLUE", DebugZones.CaptureZone, zName, coalition.side.BLUE)
      addCommand(zMenu, "Capture to RED", DebugZones.CaptureZone, zName, coalition.side.RED)
      addCommand(zMenu, "Show Status", DebugZones.GetZoneStatus, zName)
    end
  end
  
  -- Cargo Tools
  local cargoMenu = addSubMenu(rootMenu, "Cargo/CTLD Tools")
  addCommand(cargoMenu, "Show Cargo Status", DebugCargo.ShowCargoStatus)
  addCommand(cargoMenu, "Enable All Zones for CTLD", DebugCargo.EnableAllZones)
  addCommand(cargoMenu, "Spawn Capture Squad at Me", DebugCargo.SpawnCargoAtPlayer)
  addCommand(cargoMenu, "Spawn Crate at Me", DebugCargo.SpawnCrateAtPlayer)
  
  -- Cargo types submenu
  local cargoTypeMenu = addSubMenu(cargoMenu, "Spawn Specific Cargo ->")
  if Ctld and Ctld.cargoTypes then
    for name, _ in pairs(Ctld.cargoTypes) do
      addCommand(cargoTypeMenu, name .. " (Group)", DebugCargo.SpawnCargoAtPlayer, nil, name)
      addCommand(cargoTypeMenu, name .. " (Crate)", DebugCargo.SpawnCrateAtPlayer, nil, name)
    end
  end
  
  -- AI Tools
  local aiMenu = addSubMenu(rootMenu, "AI / Mission Tools")
  addCommand(aiMenu, "List Active Missions", DebugAI.ListActiveMissions)
  addCommand(aiMenu, "Trigger Counter-Attack (select zone) ->", function() end) -- placeholder
  
  local caMenu = addSubMenu(aiMenu, "Trigger Counter-Attack ->")
  if Opszones then
    for _, zone in ipairs(Opszones) do
      addCommand(caMenu, zone:GetName(), DebugAI.TriggerCounterAttack, zone:GetName())
    end
  end
  
  -- Spawn test groups
  local spawnMenu = addSubMenu(aiMenu, "Spawn Test Group ->")
  local templates = {
    "capture_b_tank", "capture_b_infantry", "capture_r_tank", "capture_r_infantry",
    "infantry_template", "manpad_template", "rpg_template", "sa15_template",
    "tank_templatet72", "tank_templatet90"
  }
  for _, tmpl in ipairs(templates) do
    if GROUP:FindByName(tmpl) then
      addCommand(spawnMenu, tmpl .. " (BLUE)", DebugAI.SpawnTestGroup, tmpl, "rene_spawn-1", coalition.side.BLUE)
      addCommand(spawnMenu, tmpl .. " (RED)", DebugAI.SpawnTestGroup, tmpl, "rene_spawn-1", coalition.side.RED)
    end
  end
  
  -- Player Tools
  local playerMenu = addSubMenu(rootMenu, "Player Tools")
  addCommand(playerMenu, "My Info", DebugPlayer.GetPlayerInfo)
  addCommand(playerMenu, "Teleport to Zone ->", function() end) -- placeholder
  
  local tpMenu = addSubMenu(playerMenu, "Teleport to Zone ->")
  if Opszones then
    for _, zone in ipairs(Opszones) do
      addCommand(tpMenu, zone:GetName(), DebugPlayer.TeleportToZone, nil, zone:GetName())
    end
  end
  
  -- Utility
  local utilMenu = addSubMenu(rootMenu, "Utilities")
  addCommand(utilMenu, "Print Mission Time", function() dprint(3, "Mission Time: %.0fs", timer.getTime()) end)
  addCommand(utilMenu, "Print All Groups", function()
    dprint(3, "=== ALL GROUPS ===")
    local setGroup = SET_GROUP:New():FilterStart()
    setGroup:ForEach(function(group)
      dprint(3, "  %s | %s | Units: %d", group:GetName(), group:GetCoalition() == coalition.side.BLUE and "BLUE" or "RED", #group:GetUnits())
    end)
  end)
  addCommand(utilMenu, "Print All Units", function()
    dprint(3, "=== ALL UNITS ===")
    local setUnit = SET_UNIT:New():FilterStart()
    setUnit:ForEach(function(unit)
      dprint(3, "  %s | %s | %s", unit:GetName(), unit:GetTypeName(), unit:GetCoalition() == coalition.side.BLUE and "BLUE" or "RED")
    end)
  end)
  
  dprint(3, "Debug radio menu created: %s", DEBUG_CONFIG.radioMenuName)
end

-- ============================================================
-- INITIALIZATION
-- ============================================================

local function init()
  if not DEBUG_CONFIG.enabled then
    dprint(1, "Debug tools disabled in config")
    return
  end
  
  dprint(3, "=== ADC Debug Tools Initializing ===")
  
  -- Wait for MOOSE to be ready
  TIMER:New(function()
    if BASE and BASE.ClassName then
      dprint(3, "MOOSE detected, building debug menu...")
      buildRadioMenu()
      
      -- Initial zone refresh
      DebugZones.RefreshZoneOwnership()
      DebugZones.ListAllZones()
      
      -- Show initial frontline
      DebugFrontline.ShowFrontline()
      
      dprint(3, "=== Debug Tools Ready ===")
      dprint(3, "Access via F10 Radio Menu > %s", DEBUG_CONFIG.radioMenuName)
    else
      dprint(2, "MOOSE not ready yet, retrying...")
      init() -- retry
    end
  end):Start(5) -- 5 second delay
end

-- Auto-initialize when loaded
init()

-- ============================================================
-- EXPORT GLOBAL DEBUG TABLE
-- ============================================================

_G.DebugTools = {
  Zones = DebugZones,
  Cargo = DebugCargo,
  Frontline = DebugFrontline,
  AI = DebugAI,
  Player = DebugPlayer,
  Config = DEBUG_CONFIG,
  Print = dprint,
}

dprint(3, "DebugTools module loaded. Use _G.DebugTools or F10 menu.")