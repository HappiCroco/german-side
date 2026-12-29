-- =========================================================
-- germanSide: the guns a man of the war can be promoted to (owner, 2026-12-28: "the weapon progression of the units are a freaking
-- mess ... I don't understand why I would upgrade the medic")
-- The game's lists are the American roles' (player.unlock), changed gun by gun into German ones: the light rifleman went from an FG 42 down to
-- a VG 1-5, a medic who had come with an StG 44 was "upgraded" to an MP 40, and an SS man who became a rifleman lost his StG for a Kar98k.
--   1. Every role has a path of its own that only goes up (PATHS, German guns).
--   2. A step that is no better than what he carries is left out: he is offered the next one up, or nothing when he has the best of his path.
--      His promotion is for something else then.
--   3. Taking a role never costs him a better gun, unless the gun is the role (the gunner's, the sniper's).
-- In a German campaign only; Classic has its shop.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

W.GUN_PATHS = {
    rifle = { "svt40", "g43", "fg42" },               -- (from a Kar98k) far shots
    light = { "svt40", "fg42", "stg44" },             -- (from a VG 1-5) quick on his feet
    gunner = { "mg15", "mg34", "mg42" },              -- (from a ZB 26)
    sniper = { "scopedG43", "scopedK98", "scopedG33" },
    scout = { "vg15", "svt40", "fg42" },              -- he sees far, so he shoots far
    medic = { "mp40", "m38", "stg44" },               -- close to the others, and he has to live
    comms = { "mp40", "m38", "g43" },                 -- he stays back
    officer = { "mp40", "g43", "stg44" },
    engy = { "mp40", "m38", "stg44" }, sapper = { "mp40", "m38", "stg44" },
    intel = { "mp40", "m38", "stg44" },
    commando = { "mp40", "m38", "stenMKVI" },         -- the silenced one
}
W.GUN_START = { light = "vg15" }                      -- instead of the game's (the carbine, our SVT-40: now a step of his)
-- how good a gun is, only to say which of two is better
W.GUN_RANK = { g33 = 1, k98 = 2, g98 = 2, springfield = 2, shotgun = 2.5, mp40 = 3, ppsh41 = 3, vg15 = 3, mp41 = 3.5, m38 = 4, svt40 = 4.5, g43 = 5, zb26 = 5, mg15 = 5.5,
    fg42 = 6, mg34 = 7, stg44 = 7, irstg44 = 7, mg42 = 8, stenMKVI = 6.5, scopedG43 = 10, scopedK98 = 11, scopedG33 = 12 }
local OWN_GUN = { gunner = true, sniper = true }      -- the role is the gun

local function rank(tag) return W.GUN_RANK[tag or ""] or 0 end
local function here() return type(player) == "table" and type(player.unlock) == "table" and G.inGermanCampaign() end

-- 1. the paths, where the game (and a teammate's window) looks for them
function W.fitPaths()
    if not here() then return end
    for role, path in pairs(W.GUN_PATHS) do
        local list = player.unlock[role]
        if type(list) ~= "table" or list[1] ~= path[1] or list[2] ~= path[2] or list[3] ~= path[3] then player.unlock[role] = { path[1], path[2], path[3] } end
    end
end

-- 2. how many steps of his path are behind him, the ones that wouldn't be better counted; 3: nothing left
function W.gunSteps(d)
    local n = tonumber(d.weaponUpgrade) or 0
    local path = W.GUN_PATHS[d.spec or ""]
    if not path then return n end
    local has = type(d.weapon) == "table" and ((d.primarySwap or "") ~= "" and d.primarySwap or d.weapon.tag) -- (an AT rifle in his hands: his own gun)
    has = rank(has and G.ownGun(has) or has)
    while n < 3 and rank(path[n + 1]) <= has do n = n + 1 end
    return n
end

local function shown() -- the man whose menu is open
    if not here() or not convertedId or specID == nil then return nil end
    local i = convertedId(specID)
    return type(i) == "number" and i > 0 and player.deployedTroops[i] or nil
end
local function fitted(fn, ...) -- fn sees his steps as they are; put back after
    local d = shown()
    if not d then return fn(...) end
    local real = d.weaponUpgrade
    d.weaponUpgrade = W.gunSteps(d)
    local results = { pcall(fn, ...) }
    d.weaponUpgrade = real
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local vanillaText = weaponTextSelector
function weaponTextSelector(...)
    local d = shown()
    if d and W.gunSteps(d) >= 3 then return "" end -- (nothing better: the game would ask for a fourth gun and stop)
    return fitted(vanillaText, ...)
end
local vanillaMenu = displaySkillMenu
function displaySkillMenu(...) return fitted(vanillaMenu, ...) end
local vanillaEngine = buttonEngine
function buttonEngine(...)
    W.fitPaths()
    local d = shown() -- (as fitted does, but calling the game's itself: QuarterMaster's conflict check doesn't see a call through a helper)
    local real = d and d.weaponUpgrade
    if d then d.weaponUpgrade = W.gunSteps(d) end
    local results = { vanillaEngine(...) }
    if d then d.weaponUpgrade = real end
    return unpack(results)
end
local vanillaSelect = weaponSelectButton
function weaponSelectButton(...)
    local d = shown()
    if d then
        W.fitPaths()
        local n = W.gunSteps(d)
        if n >= 3 then return end -- (nothing better: his promotion stays)
        d.weaponUpgrade = n
    end
    return vanillaSelect(...)
end

-- 3. a role taken
local vanillaSpecClick = specClick
function specClick(spec, ...)
    local d = shown()
    local had, was = d and type(d.weapon) == "table" and d.weapon.tag, d and d.spec
    local results = { vanillaSpecClick(spec, ...) }
    if d and had and d.spec == spec and was ~= spec then
        if W.GUN_START[spec] then weaponCreator(d.weapon, W.GUN_START[spec]) end
        G.rearm(d)
        had = G.ownGun(had) or had
        if not OWN_GUN[spec] and rank(had) > rank(d.weapon.tag) then weaponCreator(d.weapon, had) end
    end
    return unpack(results)
end

return W
