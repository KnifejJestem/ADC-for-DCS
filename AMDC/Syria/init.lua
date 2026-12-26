local amdcdir = [[l10n\DEFAULT\]]

-- Load main mission
assert(loadfile(amdcdir .. "AMDC_Syria.lua"))()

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
