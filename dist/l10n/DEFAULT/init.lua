--[[
  ============================================================================
  ADC Mission - l10n/DEFAULT/init.lua
  ============================================================================
  
  MISSION ENTRY POINT - Place this file inside your .miz at:
    l10n/DEFAULT/init.lua
  
  This file loads all mission scripts using RELATIVE paths only. No hardcoded
  absolute paths, no desanitization required. Works regardless of where the
  .miz is installed.
  
  INSTALLATION:
  1. Open your mission.miz (it's a ZIP file)
  2. Create/add these files inside:
     l10n/DEFAULT/init.lua          <- this file
     l10n/DEFAULT/AMDC_V0.6.3.lua   <- main mission logic
     l10n/DEFAULT/scripts/DebugTools.lua
     l10n/DEFAULT/scripts/DynamicFrontline.lua
  3. Save the .miz and load it in DCS server dashboard
  ============================================================================
--]]

-- Scripts directory relative to l10n/DEFAULT/
local SCRIPTS_DIR = "l10n/DEFAULT/scripts/"

-- ============================================================================
-- STEP 1: Load main AMDC mission logic (defines OPSZONEs, Ctld, etc.)
-- ============================================================================
local function loadAmdc()
  local result, err = loadfile("l10n/DEFAULT/AMDC_V0.6.3.lua")
  if result then
    local ok, err2 = pcall(result)
    if ok then
      env.info("[ADC] AMDC_V0.6.3.lua loaded successfully")
    else
      env.info("[ADC] ERROR executing AMDC_V0.6.3.lua: " .. tostring(err2))
    end
  else
    env.info("[ADC] ERROR loading AMDC_V0.6.3.lua: " .. tostring(err))
  end
end

loadAmdc()

-- ============================================================================
-- STEP 2: Load Debug Tools (after MOOSE is initialized)
-- ============================================================================
TIMER:New(function()
  local result, err = loadfile(SCRIPTS_DIR .. "DebugTools.lua")
  if result then
    local ok, err2 = pcall(result)
    if ok then
      env.info("[ADC] DebugTools.lua loaded successfully")
    else
      env.info("[ADC] ERROR executing DebugTools.lua: " .. tostring(err2))
    end
  else
    env.info("[ADC] ERROR loading DebugTools.lua: " .. tostring(err))
  end
end):Start(10)

-- ============================================================================
-- STEP 3: Load Dynamic Frontline System (after DebugTools)
-- ============================================================================
TIMER:New(function()
  local result, err = loadfile(SCRIPTS_DIR .. "DynamicFrontline.lua")
  if result then
    local ok, err2 = pcall(result)
    if ok then
      env.info("[ADC] DynamicFrontline.lua loaded successfully")
    else
      env.info("[ADC] ERROR executing DynamicFrontline.lua: " .. tostring(err2))
    end
  else
    env.info("[ADC] ERROR loading DynamicFrontline.lua: " .. tostring(err))
  end
end):Start(15)

env.info("[ADC] Mission init.lua loading sequence started")