-- German Side on game 1.0: the game's Pioniers in US pictures for the draw, and the mod's TP spends
-- in the battle records. Plain LuaJIT (newproxy for pictures):  luajit tests/side10/costume_test.lua
local HERE = (arg and arg[0] or ""):gsub("\\", "/"):match("^(.*)/[^/]*$") or "."
local COSTUME = os.getenv("GS_COSTUME") or (HERE .. "/../../script_costume.lua")
local failed = 0
local function check(c, m) if c then print("ok   " .. m) else failed = failed + 1; print("FAIL " .. m) end end

local function picture(name)
    local p = newproxy(true)
    getmetatable(p).__index = { typeOf = function(_, t) return t == "Drawable" end }
    getmetatable(p).__tostring = function() return name end
    return p
end

love = { graphics = {} }
for _, s in ipairs({ "idle", "dead", "parry", "walk1" }) do
    _G["axis_" .. s] = picture("axis_" .. s)
    _G["allied_" .. s] = picture("allied_" .. s)
end
for _, s in ipairs({ "bazooka3", "faustToss" }) do
    _G["axis_" .. s], _G["allied_" .. s] = picture("axis_" .. s), picture("allied_" .. s)
end
local pv = { frames = { idle = picture("pionier_idle"), dead = picture("pionier_dead"), parry = picture("pionier_parry"),
    bazooka3 = picture("pionier_bazooka3"), crawl = picture("pionier_crawl") } }
pv.frames.faustToss = pv.frames.bazooka3
local gameFrames = {}
for k, v in pairs(pv.frames) do gameFrames[k] = v end
package.loaded["includes/pionierVisual"] = pv

local seen
function drawState0() seen = {}; for k, v in pairs(pv.frames) do seen[k] = v end end
player = { gameType = 1, gsSide = "german", deployedTroops = {}, deco = {}, tp = 10 }

dofile(COSTUME)
local G = germanSide
drawState0()
check(seen.idle == _G.allied_idle and seen.dead == _G.allied_dead and seen.parry == _G.allied_parry,
    "during the draw a Pionier wears the US rifleman's pictures, his body too")
check(seen.bazooka3 == _G.allied_bazooka3 and seen.faustToss == _G.allied_faustToss,
    "his Panzerfaust shot and toss are the US rifleman's")
check(seen.crawl == gameFrames.crawl, "a state with no US picture keeps the game's")
local back = true
for k, v in pairs(gameFrames) do if pv.frames[k] ~= v then back = false end end
check(back, "after the draw the game's Pionier pictures are back")
player.gsSide = "us"
drawState0()
check(seen.idle == gameFrames.idle, "on the U.S. side the game's own")

-- TP: the mod's spends go to the battle records, and a lent price is booked at what was paid
local booked = 0
BattleRecords = {
    spend = function(p, n) booked = booked + n; return p.tp - n end,
    addCareer = function(p, total, n) return total + n end,
}
player = { gameType = 1, gsSide = "german", tp = 10, sessionTPSpent = 0, tpSpentTotal = 5 }
G.spendTP(3)
check(player.tp == 7 and booked == 3 and player.sessionTPSpent == 3 and player.tpSpentTotal == 8, "G.spendTP books through BattleRecords")
booked = 0
player.tp = 7 + 3 -- (the game's price is 3 more than ours: lent)
G.atRecordedPrice(3, function() player.tp = BattleRecords.spend(player, 7) end)
check(player.tp == 3 and booked == 4, "a lent price is booked at what was paid (7 - 3)")
check(BattleRecords.spend ~= nil and select(2, pcall(function() return BattleRecords.spend(player, 1) end)) == 2,
    "BattleRecords.spend is the game's again after")
BattleRecords = nil
player = { tp = 4 }
G.spendTP(1)
check(player.tp == 3 and player.tpSpentTotal == 1, "without BattleRecords it still takes the TP")

print(failed == 0 and "costume_test: all checks pass" or ("costume_test: " .. failed .. " FAILED"))
if failed > 0 then error("costume_test failed") end
