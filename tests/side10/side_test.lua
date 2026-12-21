-- German Side's side switch on game 1.0: script_side.lua against stand-ins for the game's ProfileStore
-- and its Classic entry (trenchMenu.lua's enter). Plain LuaJIT, no window:  luajit tests/side10/side_test.lua
local HERE = (arg and arg[0] or ""):gsub("\\", "/"):match("^(.*)/[^/]*$") or "."
local SIDE = os.getenv("GS_SIDE") or (HERE .. "/../../script_side.lua")
local failed = 0
local function check(c, m) if c then print("ok   " .. m) else failed = failed + 1; print("FAIL " .. m) end end

local function copy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local o = {}
    seen[v] = o
    for k, x in pairs(v) do o[copy(k, seen)] = copy(x, seen) end
    return o
end

-- the game, as far as script_side.lua touches it
love = { update = function() end, math = { colorFromBytes = function() return 1, 1, 1, 1 end }, graphics = {} }
randNbr = function(n) return 1 end
isMNB2Rib = function(r) return r >= 61 and r <= 87 end
disk = {}
saves, upgrades = 0, 0
ProfileStore = {}
function ProfileStore.load(slot)
    if disk[slot] == nil then return nil, "missing" end
    local p = copy(disk[slot])
    p.bloop = 0
    ProfileStore.upgrade(p)
    return p
end
function ProfileStore.loadOrNew(slot)
    local p = ProfileStore.load(slot)
    if p then return p end
    local previous = player
    player = {}
    newProfile()
    player.bloop = 0
    ProfileStore.upgrade(player)
    p = player
    player = previous
    p.gameType = slot == "saveMNB2.lua" and 1 or 0
    p.gameState = 1
    return p
end
function ProfileStore.save(slot, p)
    if p.mazocore then slot = "saveMazocore.lua" end
    saves = saves + 1
    disk[slot] = copy(p)
    return true
end
function ProfileStore.upgrade(p) upgrades = upgrades + 1; p.upgraded = (p.upgraded or 0) + 1 end
function newProfile() player.rank, player.dayz, player.gainz, player.ribs, player.maxWave = 1, 1, 1, {}, 0 end
-- trenchMenu.lua's enter(false), the parts that touch the save
function menu_classicButton()
    if player.gameType ~= 0 or player.mazocore then return false, "Return to the main menu first." end
    local classic, reason = ProfileStore.load("saveMNB2.lua")
    if not classic and reason ~= "missing" then return false, "Could not read" end
    if not ProfileStore.save("saveMNB3.lua", player) then return false end
    local fresh = not classic
    if fresh then classic = ProfileStore.loadOrNew("saveMNB2.lua") end
    classic.gameType = 1
    if fresh then ProfileStore.save("saveMNB2.lua", classic) end
    player = classic
    return true
end
resetOk = true
function op_resetClassicButton()
    if not resetOk then return false end
    disk["saveMNB2.lua"] = nil
    ProfileStore.save("saveMNB3.lua", player)
    return true
end
local registered
QM = { Menu = { registerOption = function(mod, name, def) registered = { mod = mod, name = name, def = def } end } }

dofile(SIDE)
local G = germanSide

-- the option
check(registered and registered.mod == "german-side" and registered.def.id == "playClassicAs", "the option is registered under the mod id")
check(registered.def.default == nil, "it has no default (an old save's side stays chosen)")
local function campaign() player = copy(disk["saveMNB3.lua"]) or { gameType = 0, gameState = 1, ribs = {}, maxWave = 0 } end
local function menuFrame() love.update(0.016) end
local function pick(side) registered.def.set(side); menuFrame() end
local function toMenu() player = copy(disk["saveMNB3.lua"]) end

campaign()
check(registered.def.get() == "us", "a save never switched shows U.S. Army")
-- a pick made mid-battle waits for the main menu
player.gameType = 1
registered.def.set("german"); menuFrame()
check(player.gsWantSide == nil, "not applied in a battle")
player.gameType = 0
menuFrame()
check(player.gsWantSide == "german" and G.chosenSide() == "german", "applied on the main menu")
check(disk["saveMNB3.lua"] and disk["saveMNB3.lua"].gsWantSide == "german", "the menu profile saved through ProfileStore")

-- Classic with no save yet: a German career from the start
check(menu_classicButton() == true, "Classic opens (no save)")
check(player.gameType == 1 and player.gsSide == "german", "the new career is the German side's")
check(G.pendingSide == nil, "the pick is only for the Classic button")
player.marker = "german career"
ProfileStore.save("saveMNB2.lua", player)

-- switch to the U.S. side: the German career rides inside
toMenu()
pick("us")
check(G.chosenSide() == "us", "switched to U.S. Army")
local before = upgrades
check(menu_classicButton() == true, "Classic opens (U.S. side)")
check(player.gsSide == "us" and player.gameType == 1 and player.marker == nil, "a new U.S. career on top")
check(type(player.gsOther) == "table" and player.gsOther.marker == "german career", "the German career rides inside")
check(upgrades > before, "the new career went through the save upgrades")
player.marker = "us career"
ProfileStore.save("saveMNB2.lua", player)

-- back to the Germans: the career that rode inside is upgraded as it comes on top
toMenu()
pick("german")
local nestedUpgrades = disk["saveMNB2.lua"].gsOther.upgraded or 0
check(menu_classicButton() == true, "Classic opens (German side again)")
check(player.gsSide == "german" and player.marker == "german career", "the German career is back on top")
check((player.upgraded or 0) > nestedUpgrades, "and went through the save upgrades")
check(player.gsOther and player.gsOther.marker == "us career" and player.gsOther.gsOther == nil, "the U.S. career rides inside, one deep")
ProfileStore.save("saveMNB2.lua", player)

-- other loads of the Classic save are left alone
toMenu()
local plain = ProfileStore.load("saveMNB2.lua")
check(plain.gsSide == "german", "a load outside the Classic button is the save as it is")

-- reset Classic: only the chosen side's career goes
toMenu()
pick("us")
check(op_resetClassicButton() == true, "reset runs")
check(disk["saveMNB2.lua"] and disk["saveMNB2.lua"].marker == "german career" and disk["saveMNB2.lua"].gsOther == nil,
    "the German career is kept, the U.S. one reset")
local kept = copy(disk["saveMNB2.lua"])
resetOk = false
toMenu()
pick("german")
check(op_resetClassicButton() == false, "a reset that fails says so")
check(disk["saveMNB2.lua"].marker == kept.marker and disk["saveMNB2.lua"].gsSide == kept.gsSide, "and the save is left as it was")
resetOk = true

-- the call as before 1.0 (no arguments): the global player and the noted side
player = { gameType = 1, gsSide = "us", marker = "x" }
G.pendingSide = "german"
G.pickClassicSide()
check(player.gsSide == "german" and player.gsOther and player.gsOther.marker == "x" and G.pendingSide == nil, "pickClassicSide() as before")

-- Mazocore's profile is never switched
player = { gameType = 0, gameState = 1, mazocore = {}, ribs = {} }
registered.def.set("us"); menuFrame()
check(player.gsWantSide == nil, "no switch while Mazocore's profile is in")

print(failed == 0 and "side_test: all checks pass" or ("side_test: " .. failed .. " FAILED"))
if failed > 0 then error("side_test failed") end
