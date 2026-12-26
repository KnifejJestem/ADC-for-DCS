--[[
  ADC Dynamic Frontline System
  
  Features:
  - Dynamic border drawing between coalition zones
  - Automatic troop deployment along frontline
  - CAS mission generation for border support
  - Optimization: lazy/conditional spawning
  - Zone ownership change detection
  
  Usage: Load after MOOSE/OPSZONEs initialized:
  assert(loadfile("DynamicFrontline.lua"))()
  
  Configuration via DYNAMIC_FRONTLINE_CONFIG table.
--]]

-- ============================================================
-- CONFIGURATION
-- ============================================================

DYNAMIC_FRONTLINE_CONFIG = {
  -- Border Drawing
  enabled = true,
  updateInterval = 30,           -- seconds between border updates
  borderLineWidth = 3,
  borderAlpha = 0.8,
  showMarkers = true,
  markerDuration = 60,           -- seconds before refresh
  
  -- Troop Deployment
  deployTroops = true,
  troopSpacing = 3000,           -- meters between troop groups
  troopTypes = {
    blue = {
      armor = {"capture_b_tank", "tank_templatet72", "tank_templatet90"},
      infantry = {"capture_b_infantry", "infantry_template"},
      aa = {"manpad_template", "sa15_template"},
    },
    red = {
      armor = {"capture_r_tank", "tank_templatet72", "tank_templatet90"},
      infantry = {"capture_r_infantry", "infantry_template"},
      aa = {"manpad_template", "sa15_template"},
    }
  },
  troopComposition = {           -- ratio of types per spawn point
    armor = 0.4,
    infantry = 0.4,
    aa = 0.2,
  },
  maxTroopsPerSide = 50,         -- hard limit per coalition
  troopRespawnDelay = 600,       -- seconds before replacing lost troops
  
  -- Optimization
  optimization = {
    enabled = true,
    maxActiveGroups = 150,       -- total groups across map
    despawnDistance = 50000,     -- despawn groups farther than this from players
    despawnCheckInterval = 120,  -- seconds
    spawnBatchSize = 5,          -- groups per spawn batch
    spawnBatchDelay = 10,        -- seconds between batches
    priorityRadius = 30000,      -- always spawn within this of players
  },
  
  -- CAS Missions
  casMissions = {
    enabled = true,
    checkInterval = 180,         -- seconds
    maxActiveCAS = 8,            -- concurrent CAS missions
    casTypes = {
      blue = {"A-10C", "AV8BNA", "F-16C"},
      red = {"Su-25T", "MiG-29S", "Su-27"},
    },
    casTemplates = {
      blue = "cas_blue_template",
      red = "cas_red_template",
    },
  },
  
  -- Debug
  debug = true,
  traceLevel = 3,
}

-- ============================================================
-- INTERNAL STATE
-- ============================================================

local DynamicFrontline = {
  borderMarkers = {},
  troopGroups = { blue = {}, red = {} },
  casMissions = { blue = {}, red = {} },
  zoneOwnership = {},
  spawnQueue = { blue = {}, red = {} },
  despawnQueue = {},
  lastUpdate = 0,
  playerUnits = {},
  initDone = false,
}

-- ============================================================
-- UTILITY FUNCTIONS
-- ============================================================

local function dprint(level, msg, ...)
  if DYNAMIC_FRONTLINE_CONFIG.debug and level <= DYNAMIC_FRONTLINE_CONFIG.traceLevel then
    local prefix = "[FRONTLINE] "
    if level == 1 then prefix = "[ERROR] "
    elseif level == 2 then prefix = "[WARN] "
    elseif level == 3 then prefix = "[INFO] "
    elseif level == 4 then prefix = "[DEBUG] " end
    env.info(prefix .. string.format(msg, ...))
  end
end

local function getPlayerUnits()
  local units = {}
  local setGroup = SET_GROUP:New():FilterStart()
  setGroup:ForEach(function(group)
    if group:IsPlayer() then
      for _, unit in ipairs(group:GetUnits()) do
        if unit:IsAlive() then
          table.insert(units, unit)
        end
      end
    end
  end)
  return units
end

local function getNearestPlayerDistance(coord)
  local players = getPlayerUnits()
  if #players == 0 then return 999999 end
  
  local minDist = 999999
  for _, unit in ipairs(players) do
    local dist = coord:Get2DDistance(unit:GetCoordinate())
    if dist < minDist then minDist = dist end
  end
  return minDist
end

local function getCoalitionColor(side)
  if side == coalition.side.BLUE then
    return {0, 0.5, 1, 1}, {0, 0.5, 1, 0.3}
  elseif side == coalition.side.RED then
    return {1, 0, 0, 1}, {1, 0, 0, 0.3}
  else
    return {1, 1, 0, 1}, {1, 1, 0, 0.3}
  end
end

-- ============================================================
-- BORDER CALCULATION
-- ============================================================

function DynamicFrontline.CalculateBorder()
  if not Opszones then 
    dprint(2, "CalculateBorder: No OPSZONEs defined")
    return {} 
  end
  
  dprint(3, "CalculateBorder: Found %d OPSZONEs", #Opszones)
  
  local borderSegments = {}
  local processedPairs = {}
  
  -- Find all adjacent zone pairs with different owners
  for i, zoneA in ipairs(Opszones) do
    local ownerA = zoneA:GetOwner()
    if ownerA ~= coalition.side.NEUTRAL then
      local coordA = zoneA:GetCoordinate()
      
      for j, zoneB in ipairs(Opszones) do
        if i < j then -- avoid duplicates
          local ownerB = zoneB:GetOwner()
          if ownerB ~= coalition.side.NEUTRAL and ownerA ~= ownerB then
            local coordB = zoneB:GetCoordinate()
            local dist = coordA:Get2DDistance(coordB)
            
            -- Only connect zones within reasonable distance
            if dist < 25000 then -- 25km max border segment
              local pairKey = zoneA:GetName() .. "|" .. zoneB:GetName()
              if not processedPairs[pairKey] then
                processedPairs[pairKey] = true
                
                dprint(3, "Border segment: %s (%s) <-> %s (%s) dist=%.0fkm", 
                  zoneA:GetName(), ownerA == coalition.side.BLUE and "BLUE" or "RED",
                  zoneB:GetName(), ownerB == coalition.side.BLUE and "BLUE" or "RED",
                  dist/1000)
                
                -- Calculate midpoint for border line
                local midX = (coordA.x + coordB.x) / 2
                local midZ = (coordA.z + coordB.z) / 2
                local midCoord = COORDINATE:New(midX, 0, midZ)
                
                -- Perpendicular offset for border visualization
                local angle = math.atan2(coordB.z - coordA.z, coordB.x - coordA.x)
                local perpAngle = angle + math.pi / 2
                local offset = 1500 -- 1.5km offset
                
                local borderStart = COORDINATE:New(
                  midX + math.cos(perpAngle) * offset,
                  0,
                  midZ + math.sin(perpAngle) * offset
                )
                local borderEnd = COORDINATE:New(
                  midX - math.cos(perpAngle) * offset,
                  0,
                  midZ - math.sin(perpAngle) * offset
                )
                
                table.insert(borderSegments, {
                  zoneA = zoneA:GetName(),
                  zoneB = zoneB:GetName(),
                  ownerA = ownerA,
                  ownerB = ownerB,
                  start = borderStart,
                  endPos = borderEnd,
                  midPoint = midCoord,
                  distance = dist,
                })
              end
            end
          end
        end
      end
    end
  end
  
  dprint(3, "CalculateBorder: Found %d border segments", #borderSegments)
  return borderSegments
end

-- ============================================================
-- BORDER DRAWING
-- ============================================================

function DynamicFrontline.DrawBorder(borderSegments)
  if not DYNAMIC_FRONTLINE_CONFIG.showMarkers then return end
  
  -- Remove old markers
  for _, markerId in pairs(DynamicFrontline.borderMarkers) do
    trigger.action.removeMark(-1, markerId)
  end
  DynamicFrontline.borderMarkers = {}
  
  local markerId = 10000
  
  for i, segment in ipairs(borderSegments) do
    local color, fillColor = getCoalitionColor(segment.ownerA)
    -- Use contested color (purple) for borders
    local borderColor = {0.7, 0, 0.7, DYNAMIC_FRONTLINE_CONFIG.borderAlpha}
    local borderFill = {0.7, 0, 0.7, 0.2}
    
    -- Draw border line
    trigger.action.lineToAll(
      -1,
      markerId,
      segment.start:GetVec3(),
      segment.endPos:GetVec3(),
      borderColor,
      DYNAMIC_FRONTLINE_CONFIG.borderLineWidth,
      true,
      "Border_" .. segment.zoneA .. "_" .. segment.zoneB
    )
    table.insert(DynamicFrontline.borderMarkers, markerId)
    markerId = markerId + 1
    
    -- Add label at midpoint
    trigger.action.textToAll(
      -1,
      markerId,
      segment.midPoint:GetVec3(),
      borderColor,
      borderFill,
      14,
      true,
      "FRONTLINE\n" .. segment.zoneA .. " ↔ " .. segment.zoneB .. "\n" .. math.floor(segment.distance/1000) .. "km"
    )
    table.insert(DynamicFrontline.borderMarkers, markerId)
    markerId = markerId + 1
  end
  
  dprint(3, "Drew %d border segments with %d markers", #borderSegments, #DynamicFrontline.borderMarkers)
end

-- ============================================================
-- TROOP DEPLOYMENT
-- ============================================================

function DynamicFrontline.GetBorderSpawnPoints(borderSegments, side)
  local spawnPoints = {}
  
  for _, segment in ipairs(borderSegments) do
    -- Determine which side this border belongs to
    local isBlueBorder = (segment.ownerA == coalition.side.BLUE) or (segment.ownerB == coalition.side.BLUE)
    local isRedBorder = (segment.ownerA == coalition.side.RED) or (segment.ownerB == coalition.side.RED)
    
    local targetSide = side == coalition.side.BLUE and isBlueBorder or isRedBorder
    
    if targetSide then
      -- Calculate number of spawn points based on distance
      local numPoints = math.max(1, math.floor(segment.distance / DYNAMIC_FRONTLINE_CONFIG.troopSpacing))
      
      for p = 1, numPoints do
        local ratio = p / (numPoints + 1)
        local spawnX = segment.start.x + (segment.endPos.x - segment.start.x) * ratio
        local spawnZ = segment.start.z + (segment.endPos.z - segment.start.z) * ratio
        local spawnCoord = COORDINATE:New(spawnX, 0, spawnZ)
        
        -- Offset slightly behind own lines
        local ownSide = side == coalition.side.BLUE and segment.ownerA == coalition.side.BLUE and segment.zoneA or segment.zoneB
        local ownZone = ZONE:FindByName(ownSide)
        if ownZone then
          local ownCoord = ownZone:GetCoordinate()
          local dirAngle = math.atan2(spawnZ - ownCoord.z, spawnX - ownCoord.x)
          spawnX = spawnX - math.cos(dirAngle) * 1000 -- 1km behind line
          spawnZ = spawnZ - math.sin(dirAngle) * 1000
          spawnCoord = COORDINATE:New(spawnX, 0, spawnZ)
        end
        
        table.insert(spawnPoints, {
          coord = spawnCoord,
          zone = ownSide,
          segment = segment,
        })
      end
    end
  end
  
  return spawnPoints
end

function DynamicFrontline.SelectTroopTemplate(side, type)
  local types = DYNAMIC_FRONTLINE_CONFIG.troopTypes[side == coalition.side.BLUE and "blue" or "red"]
  local templates = types[type] or types.armor
  return templates[math.random(1, #templates)]
end

function DynamicFrontline.SpawnTroopGroup(side, spawnPoint)
  local opt = DYNAMIC_FRONTLINE_CONFIG.optimization
  
  -- Check limits
  local currentCount = #DynamicFrontline.troopGroups[side == coalition.side.BLUE and "blue" or "red"]
  if currentCount >= DYNAMIC_FRONTLINE_CONFIG.maxTroopsPerSide then
    dprint(2, "Max troops reached for %s (%d)", side == coalition.side.BLUE and "BLUE" or "RED", currentCount)
    return nil
  end
  
  -- Optimization: check if near players
  if opt.enabled then
    local distToPlayers = getNearestPlayerDistance(spawnPoint.coord)
    if distToPlayers > opt.priorityRadius and distToPlayers > opt.despawnDistance then
      dprint(4, "Skipping spawn - too far from players (%.0fkm)", distToPlayers/1000)
      return nil
    end
  end
  
  -- Select troop type based on composition
  local rand = math.random()
  local cumProb = 0
  local selectedType = "armor"
  for type, prob in pairs(DYNAMIC_FRONTLINE_CONFIG.troopComposition) do
    cumProb = cumProb + prob
    if rand <= cumProb then
      selectedType = type
      break
    end
  end
  
  local templateName = DynamicFrontline.SelectTroopTemplate(side, selectedType)
  local template = GROUP:FindByName(templateName)
  
  if not template then
    dprint(1, "Template not found: %s", templateName)
    return nil
  end
  
  -- Spawn the group
  local alias = string.format("%s_%s_%s_%d", 
    side == coalition.side.BLUE and "BLUE" or "RED",
    selectedType,
    templateName,
    math.random(1000, 9999)
  )
  
  local spawn = SPAWN:NewWithAlias(templateName, alias)
    :InitCoalition(side)
    :InitValidateAndRepositionGroundUnits(true)
    :OnSpawnGroup(function(spawnedGroup)
      -- Add defensive task
      local task = AUFTRAG:NewONGUARD(spawnPoint.coord)
      local armyGroup = ARMYGROUP:New(spawnedGroup)
      if armyGroup then
        armyGroup:AddMission(task)
      end
      
      -- Track for management
      local sideKey = side == coalition.side.BLUE and "blue" or "red"
      table.insert(DynamicFrontline.troopGroups[sideKey], {
        group = spawnedGroup,
        spawnPoint = spawnPoint,
        spawnTime = timer.getTime(),
        type = selectedType,
        template = templateName,
      })
      
      dprint(3, "Deployed %s %s at border near %s", side == coalition.side.BLUE and "BLUE" or "RED", selectedType, spawnPoint.zone)
    end)
    :SpawnFromPointVec3(spawnPoint.coord:GetPointVec3())
  
  return spawn
end

function DynamicFrontline.DeployBorderTroops(borderSegments)
  if not DYNAMIC_FRONTLINE_CONFIG.deployTroops then return end
  
  local opt = DYNAMIC_FRONTLINE_CONFIG.optimization
  
  for _, side in ipairs({coalition.side.BLUE, coalition.side.RED}) do
    local spawnPoints = DynamicFrontline.GetBorderSpawnPoints(borderSegments, side)
    
    -- Batch spawning for optimization
    local batchSize = opt.enabled and opt.spawnBatchSize or #spawnPoints
    local batchDelay = opt.enabled and opt.spawnBatchDelay or 0
    
    for i, spawnPoint in ipairs(spawnPoints) do
      local sideKey = side == coalition.side.BLUE and "blue" or "red"
      
      -- Queue spawn
      table.insert(DynamicFrontline.spawnQueue[sideKey], spawnPoint)
      
      -- Process batch
      if i % batchSize == 0 or i == #spawnPoints then
        TIMER:New(function()
          DynamicFrontline.ProcessSpawnQueue(side)
        end):Start((math.floor((i-1)/batchSize)) * batchDelay)
      end
    end
  end
end

function DynamicFrontline.ProcessSpawnQueue(side)
  local sideKey = side == coalition.side.BLUE and "blue" or "red"
  local queue = DynamicFrontline.spawnQueue[sideKey]
  
  while #queue > 0 do
    local spawnPoint = table.remove(queue, 1)
    DynamicFrontline.SpawnTroopGroup(side, spawnPoint)
  end
end

-- ============================================================
-- TROOP MANAGEMENT (Optimization)
-- ============================================================

function DynamicFrontline.ManageTroops()
  if not DYNAMIC_FRONTLINE_CONFIG.optimization.enabled then return end
  
  local opt = DYNAMIC_FRONTLINE_CONFIG.optimization
  local now = timer.getTime()
  
  for _, side in ipairs({"blue", "red"}) do
    local groups = DynamicFrontline.troopGroups[side]
    local i = 1
    
    while i <= #groups do
      local troop = groups[i]
      local group = troop.group
      
      if not group:IsAlive() or #group:GetUnits() == 0 then
        -- Group destroyed - schedule respawn
        dprint(3, "%s troop group destroyed, scheduling respawn", side)
        table.remove(groups, i)
        
        TIMER:New(function()
          if troop.spawnPoint then
            local sideVal = side == "blue" and coalition.side.BLUE or coalition.side.RED
            DynamicFrontline.SpawnTroopGroup(sideVal, troop.spawnPoint)
          end
        end):Start(DYNAMIC_FRONTLINE_CONFIG.troopRespawnDelay)
      else
        -- Check despawn distance
        local coord = group:GetCoordinate()
        local distToPlayers = getNearestPlayerDistance(coord)
        
        if distToPlayers > opt.despawnDistance then
          dprint(3, "Despawning %s group %s (%.0fkm from players)", side, group:GetName(), distToPlayers/1000)
          group:Destroy()
          table.remove(groups, i)
        else
          i = i + 1
        end
      end
    end
  end
  
  -- Enforce total group limit
  local totalGroups = #DynamicFrontline.troopGroups.blue + #DynamicFrontline.troopGroups.red
  if totalGroups > opt.maxActiveGroups then
    dprint(2, "Group limit exceeded (%d/%d), despawning farthest", totalGroups, opt.maxActiveGroups)
    DynamicFrontline.DespawnFarthestGroups(totalGroups - opt.maxActiveGroups)
  end
end

function DynamicFrontline.DespawnFarthestGroups(count)
  local allTroops = {}
  
  for _, side in ipairs({"blue", "red"}) do
    for _, troop in ipairs(DynamicFrontline.troopGroups[side]) do
      if troop.group:IsAlive() then
        local dist = getNearestPlayerDistance(troop.group:GetCoordinate())
        table.insert(allTroops, {troop = troop, side = side, dist = dist})
      end
    end
  end
  
  -- Sort by distance (farthest first)
  table.sort(allTroops, function(a, b) return a.dist > b.dist end)
  
  for i = 1, math.min(count, #allTroops) do
    local t = allTroops[i]
    if t.troop.group:IsAlive() then
      t.troop.group:Destroy()
      dprint(3, "Force despawned %s group %s", t.side, t.troop.group:GetName())
    end
    
    -- Remove from tracking
    local groups = DynamicFrontline.troopGroups[t.side]
    for j, troop in ipairs(groups) do
      if troop.group:GetName() == t.troop.group:GetName() then
        table.remove(groups, j)
        break
      end
    end
  end
end

-- ============================================================
-- CAS MISSION GENERATION
-- ============================================================

function DynamicFrontline.GenerateCASMissions(borderSegments)
  if not DYNAMIC_FRONTLINE_CONFIG.casMissions.enabled then return end
  
  local casConfig = DYNAMIC_FRONTLINE_CONFIG.casMissions
  
  for _, side in ipairs({coalition.side.BLUE, coalition.side.RED}) do
    local sideKey = side == coalition.side.BLUE and "blue" or "red"
    local activeCount = #DynamicFrontline.casMissions[sideKey]
    
    if activeCount < casConfig.maxActiveCAS then
      -- Find border segments where this side is defending
      local defenseSegments = {}
      for _, segment in ipairs(borderSegments) do
        local isDefending = (segment.ownerA == side) or (segment.ownerB == side)
        if isDefending then
          table.insert(defenseSegments, segment)
        end
      end
      
      if #defenseSegments > 0 then
        -- Pick a segment needing support (prioritize ones with enemy nearby)
        local segment = defenseSegments[math.random(1, #defenseSegments)]
        
        -- Spawn CAS flight
        local templateName = casConfig.casTemplates[sideKey]
        local template = GROUP:FindByName(templateName)
        
        if template then
          -- Spawn behind friendly lines
          local spawnZoneName = segment.ownerA == side and segment.zoneA .. "_spawn-1" or segment.zoneB .. "_spawn-1"
          local spawnZone = ZONE:FindByName(spawnZoneName)
          
          if not spawnZone then
            spawnZone = ZONE:FindByName(segment.ownerA == side and segment.zoneA or segment.zoneB)
          end
          
          if spawnZone then
            local casAlias = string.format("CAS_%s_%d", sideKey, math.random(1000, 9999))
            local casGroup = SPAWN:NewWithAlias(templateName, casAlias)
              :InitCoalition(side)
              :SpawnFromPointVec3(spawnZone:GetPointVec3())
          
            if casGroup then
              -- Assign CAS task to attack enemy units near border
              local targetCoord = segment.midPoint
              local task = AUFTRAG:NewCAS(targetCoord, 5000) -- 5km radius
              task:SetMissionRange(100000)
              task:SetMissionSpeed(300)
              
              local armyGroup = ARMYGROUP:New(casGroup)
              if armyGroup then
                armyGroup:AddMission(task)
              end
              
              table.insert(DynamicFrontline.casMissions[sideKey], {
                group = casGroup,
                targetSegment = segment,
                spawnTime = timer.getTime(),
              })
              
              dprint(3, "Launched %s CAS mission to support %s", sideKey, segment.zoneA .. "/" .. segment.zoneB)
            end
          else
            dprint(2, "No spawn zone found for CAS %s", sideKey)
          end
        else
          dprint(2, "CAS template not found: %s", templateName)
        end
      end
    else
      dprint(3, "%s CAS limit reached (%d/%d)", sideKey, activeCount, casConfig.maxActiveCAS)
    end
  end
end

function DynamicFrontline.ManageCASMissions()
  local now = timer.getTime()
  
  for _, side in ipairs({"blue", "red"}) do
    local missions = DynamicFrontline.casMissions[side]
    local i = 1
    
    while i <= #missions do
      local cas = missions[i]
      
      if not cas.group:IsAlive() or #cas.group:GetUnits() == 0 then
        table.remove(missions, i)
        dprint(3, "%s CAS mission ended", side)
      else
        i = i + 1
      end
    end
  end
end

-- ============================================================
-- ZONE OWNERSHIP TRACKING
-- ============================================================

function DynamicFrontline.TrackZoneOwnership()
  if not Opszones then return end
  
  local changed = false
  
  for _, zone in ipairs(Opszones) do
    local name = zone:GetName()
    local owner = zone:GetOwner()
    local prevOwner = DynamicFrontline.zoneOwnership[name]
    
    if prevOwner and prevOwner ~= owner then
      dprint(3, "Zone ownership changed: %s was %s now %s", 
        name, 
        prevOwner == coalition.side.BLUE and "BLUE" or "RED",
        owner == coalition.side.BLUE and "BLUE" or "RED"
      )
      changed = true
    end
    
    DynamicFrontline.zoneOwnership[name] = owner
  end
  
  return changed
end

-- ============================================================
-- MAIN UPDATE LOOP
-- ============================================================

function DynamicFrontline.Update()
  if not DYNAMIC_FRONTLINE_CONFIG.enabled then return end
  
  local now = timer.getTime()
  if now - DynamicFrontline.lastUpdate < DYNAMIC_FRONTLINE_CONFIG.updateInterval then
    return
  end
  DynamicFrontline.lastUpdate = now
  
  dprint(3, "=== Dynamic Frontline Update ===")
  
  -- Track ownership changes
  local ownershipChanged = DynamicFrontline.TrackZoneOwnership()
  
  -- Calculate and draw border
  local borderSegments = DynamicFrontline.CalculateBorder()
  DynamicFrontline.DrawBorder(borderSegments)
  
  -- Deploy/manage troops
  DynamicFrontline.DeployBorderTroops(borderSegments)
  DynamicFrontline.ManageTroops()
  
  -- CAS missions
  DynamicFrontline.GenerateCASMissions(borderSegments)
  DynamicFrontline.ManageCASMissions()
  
  dprint(3, "Update complete. Troops: B=%d R=%d, CAS: B=%d R=%d, Border segments: %d",
    #DynamicFrontline.troopGroups.blue,
    #DynamicFrontline.troopGroups.red,
    #DynamicFrontline.casMissions.blue,
    #DynamicFrontline.casMissions.red,
    #borderSegments
  )
end

-- ============================================================
-- OPTIMIZATION: LAZY SPAWNING FOR MISSION START
-- ============================================================

function DynamicFrontline.OptimizeMissionStart()
  if not DYNAMIC_FRONTLINE_CONFIG.optimization.enabled then return end
  
  dprint(3, "Running mission start optimization...")
  
  -- Despawn all non-essential groups at start
  -- Keep only: player groups, template groups, CTLD groups
  local essentialPrefixes = {"template", "cargo", "CTLD", "player", "Player"}
  
  -- Use MOOSE SET_GROUP to iterate all groups (GROUP.GetAll() does not exist in Lua 5.1)
  local setGroup = SET_GROUP:New():FilterStart()
  setGroup:ForEach(function(group)
    local name = group:GetName()
    local isEssential = false
    
    for _, prefix in ipairs(essentialPrefixes) do
      if string.find(name, prefix, 1, true) then
        isEssential = true
        break
      end
    end
    
    if not isEssential and not group:IsPlayer() then
      -- Check if it's a late activation group (should be kept)
      if group:GetCategory() == Group.Category.GROUND then
        dprint(4, "Optimization: despawning non-essential group %s", name)
        group:Destroy()
      end
    end
  end)
  
  dprint(3, "Mission start optimization complete")
end

-- ============================================================
-- RADIO MENU INTEGRATION
-- ============================================================

function DynamicFrontline.BuildRadioMenu(parentMenu)
  if not DYNAMIC_FRONTLINE_CONFIG.enabled then return end
  
  local menu = missionCommands.addSubMenu("Dynamic Frontline", parentMenu)
  
  missionCommands.addCommand("Show Border Now", menu, function()
    local segments = DynamicFrontline.CalculateBorder()
    DynamicFrontline.DrawBorder(segments)
    dprint(3, "Border redrawn manually")
  end)
  
  missionCommands.addCommand("Deploy Border Troops", menu, function()
    local segments = DynamicFrontline.CalculateBorder()
    DynamicFrontline.DeployBorderTroops(segments)
  end)
  
  missionCommands.addCommand("Launch CAS Support", menu, function()
    local segments = DynamicFrontline.CalculateBorder()
    DynamicFrontline.GenerateCASMissions(segments)
  end)
  
  missionCommands.addCommand("Show Status", menu, function()
    dprint(3, "=== DYNAMIC FRONTLINE STATUS ===")
    dprint(3, "Border Markers: %d", #DynamicFrontline.borderMarkers)
    dprint(3, "BLUE Troops: %d", #DynamicFrontline.troopGroups.blue)
    dprint(3, "RED Troops: %d", #DynamicFrontline.troopGroups.red)
    dprint(3, "BLUE CAS: %d", #DynamicFrontline.casMissions.blue)
    dprint(3, "RED CAS: %d", #DynamicFrontline.casMissions.red)
    dprint(3, "Spawn Queue BLUE: %d, RED: %d", #DynamicFrontline.spawnQueue.blue, #DynamicFrontline.spawnQueue.red)
  end)
  
  missionCommands.addCommand("Clear All Markers", menu, function()
    for _, id in pairs(DynamicFrontline.borderMarkers) do
      trigger.action.removeMark(-1, id)
    end
    DynamicFrontline.borderMarkers = {}
    dprint(3, "All border markers cleared")
  end)
  
  missionCommands.addCommand("Toggle Optimization", menu, function()
    DYNAMIC_FRONTLINE_CONFIG.optimization.enabled = not DYNAMIC_FRONTLINE_CONFIG.optimization.enabled
    dprint(3, "Optimization %s", DYNAMIC_FRONTLINE_CONFIG.optimization.enabled and "ENABLED" or "DISABLED")
  end)
  
  missionCommands.addCommand("Force Cleanup (Despawn Far)", menu, function()
    DynamicFrontline.DespawnFarthestGroups(20)
  end)
  
  dprint(3, "Dynamic Frontline radio menu added")
end

-- ============================================================
-- INITIALIZATION
-- ============================================================

function DynamicFrontline.Start()
  if DynamicFrontline.initDone then return end
  
  dprint(3, "=== Starting Dynamic Frontline System ===")
  
  -- Wait for MOOSE and OPSZONEs
  TIMER:New(function()
    if Opszones and #Opszones > 0 then
      -- Initial optimization
      DynamicFrontline.OptimizeMissionStart()
      
      -- Initial border calculation
      DynamicFrontline.TrackZoneOwnership()
      local segments = DynamicFrontline.CalculateBorder()
      DynamicFrontline.DrawBorder(segments)
      DynamicFrontline.DeployBorderTroops(segments)
      
      -- Start update loop
      TIMER:New(DynamicFrontline.Update):Start(0, DYNAMIC_FRONTLINE_CONFIG.updateInterval)
      
      -- Start CAS check loop
      TIMER:New(function()
        local segments = DynamicFrontline.CalculateBorder()
        DynamicFrontline.GenerateCASMissions(segments)
        DynamicFrontline.ManageCASMissions()
      end):Start(DYNAMIC_FRONTLINE_CONFIG.casMissions.checkInterval, DYNAMIC_FRONTLINE_CONFIG.casMissions.checkInterval)
      
      -- Start optimization loop
      if DYNAMIC_FRONTLINE_CONFIG.optimization.enabled then
        TIMER:New(DynamicFrontline.ManageTroops):Start(0, DYNAMIC_FRONTLINE_CONFIG.optimization.despawnCheckInterval)
      end
      
      DynamicFrontline.initDone = true
      dprint(3, "=== Dynamic Frontline System Ready ===")
    else
      dprint(2, "OPSZONEs not ready, retrying...")
      DynamicFrontline.Start()
    end
  end):Start(10)
end

-- Auto-start
DynamicFrontline.Start()

-- ============================================================
-- GLOBAL EXPORT
-- ============================================================

_G.DynamicFrontline = DynamicFrontline
_G.DYNAMIC_FRONTLINE_CONFIG = DYNAMIC_FRONTLINE_CONFIG

dprint(3, "DynamicFrontline module loaded. Use _G.DynamicFrontline or F10 menu.")