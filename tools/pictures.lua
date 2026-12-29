-- Where every tool here writes its pictures: <workspace>/Pictures/german-side, one place outside the mod (owner, 2026-12-28: "sometimes I don't
-- even know where to get my images"). In a copy of the mod that lies elsewhere: tools/<the tool>/out, which git ignores.
--   local out = dofile(HERE .. "/../pictures.lua")
-- The same picture always gets the same name, so a new one replaces the old one.
local here = love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", "")
local root, mod = here:match("^(.*)/Mud and Blood/GitHub/%w+/([^/]+)/tools/")
local folder = root and root .. "/Pictures/" .. mod or here .. "/out"
os.execute('mkdir "' .. folder:gsub("/", "\\") .. '" 2>nul')
return folder
