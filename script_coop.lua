-- =========================================================
-- germanSide: the German side in co-op (the mnb_coop mod; owner, 2026-12-14: "real support")
-- The co-op's host runs the battle; teammates watch a mirror of the host's `player` and draw
-- it with the game's own draw code. So every look of this mod (uniforms, the US kits,
-- vehicles, planes, the reinforcement bar) shows on a teammate's window by itself: the
-- mirror carries player.gsSide. Their own game update doesn't run while they watch (the
-- co-op's update returns first), so this mod's gameplay (the numbers, the crowd, captures,
-- routs, charges, ribbons earned) stays on the host, where the battle is.
-- What the co-op is told, through its extension table (mnbCoopExtensions, which the co-op
-- reads when it needs it, so the load order doesn't matter):
--   hudMenus: the bar's menu pages (44-54), so the host replays a click made on one.
--   hudLabels: the reinforcement bar's buttons. The group and Back buttons only open and
--     close pages on the clicking player's own window (the open page is the menu number,
--     script_reinforcements.lua G.GS_MENU); a job button buys on the host, with that
--     player's TP, and the squad is theirs (the co-op's own rules for the game's buttons).
--   watchFrame: the looks-only work this mod otherwise does in its update, on a teammate's
--     window: the rank pictures, the ribbon names and pictures (a ribbon announced in the
--     battle shows its picture), and the sounds this mod makes itself.
--   sourceNames: those sounds (the owner's recorded line, the silent one) under names of
--     their own, so a teammate's window plays the same (script_voices.lua coopName).
-- Also: co-op Classic allows the team a crowd twice the game's (its size rule starts at
-- coopSizeLimit() 12 for the game's 6), and the crowd here scales the same way
-- (script_crowd.lua G.crowdScale); the defense's Americans on the west side rout west
-- (script_morale.lua). mod.json says "coop": "both": a teammate needs this mod, same version.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

mnbCoopExtensions = mnbCoopExtensions or {}
local ext = mnbCoopExtensions
ext.hudLabels = ext.hudLabels or {}
ext.watchFrame = ext.watchFrame or {}
ext.sourceNames = ext.sourceNames or setmetatable({}, { __mode = "k" })

local labels = ext.hudLabels
labels[#labels + 1] = { pattern = "^gsReinfGroup_[%w_]+$", isLocal = true }
labels[#labels + 1] = { pattern = "^gsReinfBack$", isLocal = true }
labels[#labels + 1] = { pattern = "^gsReinfJob_[%w_]+$", isLocal = false }
-- the build bar's road and big trench (script_build.lua): armed on the host for that player,
-- like the game's own build buttons; their map click comes through the co-op's move replay
labels[#labels + 1] = { pattern = "^gsBuild_[%w_]+$", isLocal = false }
-- the radio menu's Pferdewagen (script_horseCart.lua): called on the host with that player's TP
labels[#labels + 1] = { pattern = "^gsRadio_[%w_]+$", isLocal = false }
-- the vehicle menu's Flakpanzer (script_flakPanzer.lua): called on the host with that player's TP
labels[#labels + 1] = { pattern = "^gsVehicle_[%w_]+$", isLocal = false }
-- the command menu's two orders (script_orders.lua): given on the host, to that player's men, with that player's TP
labels[#labels + 1] = { pattern = "^gsOrder_[%w_]+$", isLocal = false }
-- a teammate's group sent into cover: the places its men take there (script_positions.lua), so his window and the host send them to the same
ext.groupPlaces = function(men, x, y) return G.groupPlaces and G.groupPlaces(men, x, y) end

-- the bar's menu pages (the groups, then each group's jobs): the host only replays a teammate's
-- click on a page it knows (co-op 1.3.1; 1.3.0 knew the game's 0-8 only)
ext.hudMenus = ext.hudMenus or {}
ext.hudMenus[#ext.hudMenus + 1] = { G.GS_MENU or 44, (G.GS_MENU or 44) + (G.GROUPS and #G.GROUPS or 9) }

-- a sound this mod made, by the global name it is also kept under on every machine
function G.nameSourceForCoop(src, name)
    if src ~= nil then ext.sourceNames[src] = name end
end

-- a teammate's window, every frame while they watch a co-op battle
-- Everything this mod's update makes that a drawing or a tooltip reads by name. A global the
-- host makes in its update and a teammate's never does is drawn as nothing at best and crashes
-- their game at worst (0.14.1, friend's game: the Beute crate, loot_Beute; the scoped G43 and
-- G33/40 too). So every such thing is made here as well, looks only.
function G.coopWatchFrame()
    if not (G.active and G.active()) then return end
    if G.rankPictures and love.graphics and love.graphics.newCanvas then G.rankPictures() end
    if G.applyRibbons and G.ribbonsGerman then G.applyRibbons(G.ribbonsGerman()) end
    if G.coopVoiceGlobals then G.coopVoiceGlobals() end
    if G.spoilsLooks then G.spoilsLooks() end -- the Beute crate's picture and hover line
    if G.gunLooks then G.gunLooks() end -- the scoped rifles' pictures, the gun menu's names
    if G.faustChute then G.faustChute() end -- the Panzerfaust drop's parachute (gsFaustChute)
    if G.supplyChute then G.supplyChute() end -- the supply drop's German parachute (gsSupplyChute)
    if G.updateVehicleButtons then G.updateVehicleButtons() end -- the vehicle menu's names
end
ext.watchFrame[#ext.watchFrame + 1] = G.coopWatchFrame

return G
