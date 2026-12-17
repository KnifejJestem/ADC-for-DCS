local ver = "0.6.3"
local amdcdir = [[C:\Users\knife\Desktop\AMDC for DCS\AMDC-for-DCS\AMDC\Syria\]]

-- Load main mission
assert(loadfile(amdcdir .. "AMDC_V" .. ver .. ".lua"))()

-- Load Debug Tools (after MOOSE is initialized)
-- Set DEBUG_CONFIG.enabled = false to disable
TIMER:New(function()
  assert(loadfile(amdcdir .. "DebugTools.lua"))()
end):Start(10)

-- Load Dynamic Frontline System (after DebugTools)
-- Set DYNAMIC_FRONTLINE_CONFIG.enabled = false to disable
TIMER:New(function()
  assert(loadfile(amdcdir .. "DynamicFrontline.lua"))()
end):Start(15)