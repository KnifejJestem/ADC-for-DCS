--[[
  ADC Diagnostic Init Script v2
  
  Place this as l10n/DEFAULT/init.lua inside your .miz to see what DCS can access.
  It will list the filesystem tree from DCS's perspective and test loadfile paths.
  
  Check DCS log for [ADC-DIAG] messages.
--]]

local ADC_DIAG = {}

function ADC_DIAG.log(msg)
  env.info("[ADC-DIAG] " .. msg)
end

function ADC_DIAG.listDir(path, indent)
  indent = indent or ""
  local lfs_ok, lfs = pcall(require, "lfs")
  if not lfs_ok then
    ADC_DIAG.log("lfs not available (sanitized by DCS)")
    return
  end
  
  local dir = lfs.currentdir()
  ADC_DIAG.log("Current dir: " .. tostring(dir))
  
  local function scan(p, level)
    level = level or 0
    local prefix = string.rep("  ", level)
    local count = 0
    for entry in lfs.dir(p) do
      if entry ~= "." and entry ~= ".." then
        count = count + 1
        if count > 50 then
          ADC_DIAG.log(prefix .. "... (more entries)")
          break
        end
        local full = p .. "/" .. entry
        local attr = lfs.attributes(full)
        if attr and attr.mode == "directory" then
          ADC_DIAG.log(prefix .. "[DIR] " .. entry)
          scan(full, level + 1)
        else
          ADC_DIAG.log(prefix .. "[FILE] " .. entry)
        end
      end
    end
  end
  
  scan(path or ".")
end

function ADC_DIAG.testLoadfile(paths)
  for _, p in ipairs(paths) do
    local ok, err = pcall(function()
      local f = loadfile(p)
      if f then
        ADC_DIAG.log("LOADFILE OK: " .. p)
        f()
      else
        ADC_DIAG.log("LOADFILE NIL: " .. p)
      end
    end)
    if not ok then
      ADC_DIAG.log("LOADFILE ERR: " .. p .. " -> " .. tostring(err))
    end
  end
end

function ADC_DIAG.testIo(paths)
  for _, p in ipairs(paths) do
    local f, err = io.open(p, "r")
    if f then
      local content = f:read("*a")
      f:close()
      ADC_DIAG.log("IO OK: " .. p .. " (" .. #content .. " bytes)")
    else
      ADC_DIAG.log("IO FAIL: " .. p .. " -> " .. tostring(err))
    end
  end
end

-- Run diagnostics
ADC_DIAG.log("=== ADC Diagnostic Init ===")
ADC_DIAG.log("DCS Version: " .. tostring(_VERSION))

-- List current directory tree
ADC_DIAG.log("--- Directory Tree (from current dir) ---")
ADC_DIAG.listDir(".")

-- Test common loadfile paths
ADC_DIAG.log("--- Loadfile Tests ---")
local testPaths = {
  "init.lua",
  "./init.lua",
  "l10n/DEFAULT/init.lua",
  "l10n\\DEFAULT\\init.lua",
  "./l10n/DEFAULT/init.lua",
  "Scripts/init.lua",
  "Scripts/MISSION/init.lua",
  "Scripts/MISSION/init.lua",
}
ADC_DIAG.testLoadfile(testPaths)

-- Test if we can read files with io
ADC_DIAG.log("--- IO Read Tests ---")
local io_paths = {
  "init.lua",
  "./init.lua",
  "l10n/DEFAULT/init.lua",
  "./l10n/DEFAULT/init.lua",
}
ADC_DIAG.testIo(io_paths)

ADC_DIAG.log("=== ADC Diagnostic Complete ===")