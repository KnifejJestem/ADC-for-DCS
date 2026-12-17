--[[
  Quick Test Script for Debug Tools
  
  Run this in DCS mission editor console (or via trigger) to verify
  debug tools are working without waiting for auto-load.
  
  Usage: Copy-paste into mission editor "Do Script" trigger or console.
--]]

-- Test 1: Check MOOSE availability
if BASE and BASE.ClassName then
  env.info("[TEST] MOOSE available: " .. BASE.ClassName)
else
  env.info("[TEST] MOOSE NOT available")
  return
end

-- Test 2: Check OPSZONEs
if Opszones then
  env.info("[TEST] OPSZONEs found: " .. #Opszones)
  for i, z in ipairs(Opszones) do
    env.info("  " .. i .. ". " .. z:GetName() .. " | Owner: " .. (z:GetOwner() == coalition.side.BLUE and "BLUE" or "RED"))
  end
else
  env.info("[TEST] No OPSZONEs defined")
end

-- Test 3: Check CTLD
if Ctld then
  env.info("[TEST] CTLD available")
  env.info("  Coalition: " .. (Ctld.coalition == coalition.side.BLUE and "BLUE" or "RED"))
  if Ctld.cargoTypes then
    for name, _ in pairs(Ctld.cargoTypes) do
      env.info("  Cargo: " .. name)
    end
  end
else
  env.info("[TEST] CTLD NOT available")
end

-- Test 4: Check TriggerCounterAttack function
if TriggerCounterAttack then
  env.info("[TEST] TriggerCounterAttack function available")
else
  env.info("[TEST] TriggerCounterAttack NOT available")
end

-- Test 5: Check key templates
local templates = {
  "capture_b_tank", "capture_b_infantry", "capture_r_tank", "capture_r_infantry",
  "infantry_template", "manpad_template", "rpg_template", "sa15_template",
  "tank_templatet72", "tank_templatet90"
}

env.info("[TEST] Checking templates:")
for _, name in ipairs(templates) do
  local g = GROUP:FindByName(name)
  env.info("  " .. name .. ": " .. (g and "FOUND" or "MISSING"))
end

env.info("[TEST] All checks complete - DebugTools should work!")