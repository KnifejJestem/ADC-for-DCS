--[[
  ============================================================================
  ADC Mission - init.lua
  ============================================================================
  
  Entry point for ADC mission scripts. Loads all AMDC modules via dofile().
  
  INSTALLATION:
  1. Copy this file (init.lua) to: C:\Users\Knifej\Saved Games\DCS\Scripts\
  2. Copy AMDC_Syria.lua, DebugTools.lua, DynamicFrontline.lua to same folder
  3. In Mission Editor trigger: dofile("Scripts/init.lua")
  
  All files live in: C:\Users\Knifej\Desktop\ADC-for-DCS\AMDC\Syria\
  ============================================================================
--]]

-- Hardcoded paths to AMDC Syria scripts directory
local AMDC_DIR = [[C:\Users\Knifej\Desktop\ADC-for-DCS\AMDC\Syria\]]

-- Load main mission logic
local ok1, err1 = pcall(function()
  dofile(AMDC_DIR .. "AMDC_Syria.lua")
end)
if ok1 then
  env.info("[ADC] AMDC_Syria.lua loaded successfully")
else
  env.info("[ADC] ERROR loading AMDC_Syria.lua: " .. tostring(err1))
end

-- Load Debug Tools (after MOOSE initialized)
TIMER:New(function()
  local ok2, err2 = pcall(function()
    dofile(AMDC_DIR .. "DebugTools.lua")
  end)
  if ok2 then
    env.info("[ADC] DebugTools.lua loaded successfully")
  else
    env.info("[ADC] ERROR loading DebugTools.lua: " .. tostring(err2))
  end
end):Start(10)

-- Load Dynamic Frontline System
TIMER:New(function()
  local ok3, err3 = pcall(function()
    dofile(AMDC_DIR .. "DynamicFrontline.lua")
  end)
  if ok3 then
    env.info("[ADC] DynamicFrontline.lua loaded successfully")
  else
    env.info("[ADC] ERROR loading DynamicFrontline.lua: " .. tostring(err3))
  end
end):Start(15)

env.info("[ADC] Mission init.lua loading sequence started")