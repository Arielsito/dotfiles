-- colors: reapplies matugen.conf when the theme changes
local utils = require "mp.utils"
local path = mp.command_native({ "expand-path", "~~/matugen.conf" })
local last

local function apply()
  local info = utils.file_info(path)
  if not info or info.mtime == last then return end
  local first = last == nil
  last = info.mtime
  -- mpv.conf already loaded it at start
  if first then return end
  for line in io.lines(path) do
    local k, v = line:match("^([%w-]+)='?([^']*)'?$")
    if k then mp.set_property(k, v) end
  end
end

apply()
mp.add_periodic_timer(2, apply)
