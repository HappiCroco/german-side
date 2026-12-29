-- =========================================================
-- germanSide: calling support from an HQ tent in the German campaign (owner, 2026-12-26: "click on the HQ building and show up
-- a list of options from the HQ", "a right click first and then a left click to do that thing").
-- Until then a tent did nothing there: in Classic a man in one can use the radio (findValidSiggy, mnb2.lua ~2946), but a
-- campaign has no call menu, only the radio man's own three buttons (urb_engine.lua ~2238), and six units have no radio man.
-- Right click a tent: its calls. Left click one, then its spot. A man of yours has to be in the tent, and no American near
-- it. He makes the call the game's way (soldier.callID, ai.lua ~6124): his voice, a try every 5 seconds until it is
-- through, cancelled if he walks out. What is ours: the list, its waits, and at least HQ.chance percent a try (the game takes
-- his experience, so a new man never got through).
-- The Brandenburgers and the SS, who only ever have an American tent, get the Americans' own support out of it, on the
-- Americans (owner, 2026-12-26: "you also have the US tents, which should allow you to call in US support onto the [enemy]
-- position. That's a Brandenburger thing. And maybe a SS thing, for sure"): the strikes our Classic Americans fly and fire
-- (script_crowd.lua), aimed by a click. A blast asks nobody's side: whoever stands there is hit.
--   H.at(x, y)       the tent under a map point      H.state(tent)   the man who would call, or nil and why not
--   H.list()         this unit's calls               H.call(i, tent) the i-th of them    H.wait(i) seconds until it is back
-- In co-op everybody has his own list, his own waits and a man of his own in the tent; the host makes the call (script_doctrineCoop.lua).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war
local H = {}
G.hqCalls = H

G.HQ_CALLS = {
    chance = 50,  -- % a try, at least
    near = 450,   -- px: an American this close to the tent, and nobody calls
    -- id: the game's call (soldier.callID); wait: seconds, the first three as the radio man's; prompt: the game's own click for it
    calls = {
        { id = 1, name = "STRAFE", does = "An Fw 190 strafes where you click.", icon = "fw190", wait = 180, prompt = 7, shared = "timerCall1" },
        { id = 2, name = "BOMB", does = "A Stuka drops a bomb where you click.", icon = "stuka", wait = 240, prompt = 8, shared = "timerCall2" },
        { id = 3, name = "ARTILLERY", does = "An artillery barrage where you click.", icon = "leFHStrike", wait = 300, prompt = 9 },
        { id = 5, name = "SMOKE", does = "A smoke barrage where you click.", icon = "smoke", wait = 180, prompt = 9 },
        { id = 4, name = "STORCH", does = "A Storch shows you every American for a while.", icon = "storch", wait = 300 },
    },
    -- over the Americans' own radio. run(x, y): what comes (id is only what keeps the game's caller busy); plane: not on a day
    -- without American planes (a battle condition); file: the game's picture, as it is for the Americans
    american = {
        { key = "strafe", id = 3, name = "STRAFE", does = "Their own fighter strafes where you click.", file = "sprites/comms_skill_1", wait = 180, prompt = 7, plane = true,
            run = function(x, y) G.strafeRun(x, y, G.AIMED_STRAFE) end },
        { key = "bombs", id = 3, name = "P-47 BOMBS", does = "Their own P-47 drops its bombs where you click.", file = "ui/playerSkillIcon24", wait = 240, prompt = 8, plane = true,
            run = function(x, y) G.usBombs(x, y) end },
        { key = "rockets", id = 3, name = "P-38 ROCKETS", does = "Their own P-38 fires its rockets where you click.", file = "ui/playerSkillIcon23", wait = 300, prompt = 8, plane = true,
            run = function(x, y) G.rocketRun(x, y) end },
        { key = "artillery", id = 3, name = "ARTILLERY", does = "Their own artillery fires where you click.", file = "sprites/comms_skill_3", wait = 300, prompt = 9,
            run = function(x, y) germanArtyPrefire(x, y) end },
        { key = "mortars", id = 3, name = "MORTARS", does = "Their own heavy mortars fire where you click.", file = "ui/playerSkillIcon5", wait = 180, prompt = 9,
            run = function(x, y) heavyMortars(x, y, 8) end },
        { key = "report", id = 3, name = "REPORT", does = "\"Report your positions!\" You see every American for a minute.", file = "ui/playerSkillIcon8", wait = 300,
            run = function() spotAllEnemies(7) end },
    },
    bombs = { count = 4, spread = 130 },
}
local C = G.HQ_CALLS
local function key(c) return c.key or c.id end
function H.american() return W.unitOf().hq == "us" end
function H.list() return H.american() and C.american or C.calls end

local function later(action, timer, a1, a2, a3)
    local list = player.delayedAction
    list[#list + 1] = { action = action, timer = timer, arg1 = a1 or 0, arg2 = a2 or 0, arg3 = a3 or 0, arg4 = 0, arg5 = 0 }
end

-- the game's ground attack (stukaStrafe, the P-47 on this side), aimed: its bombs fall anywhere down the whole field
function G.usBombs(x, y)
    local B = C.bombs
    later("playStukaSound", 1)
    later("spawnStukaPlane", 8, x + 800)
    for _ = 1, B.count do
        later("createExplosion", 10 + randNbr(4) / 10, "stukaExplosion", x + randNbr(2 * B.spread) - B.spread, math.max(20, math.min(700, y + randNbr(2 * B.spread) - B.spread)))
    end
end

-- Their strikes ask first whether your intelligence officer, your Storch or your fighters are in the way: not in the way of these.
local function theirs(run, x, y)
    local before = {}
    for _, k in ipairs({ "counterIntelTimer", "scoutPlaneCover", "airSuperiority" }) do before[k], player[k] = player[k], 0 end
    local ok, err = pcall(run, x, y)
    for k, v in pairs(before) do player[k] = math.max(v, tonumber(player[k]) or 0) end -- (the report sets one of them itself)
    if not ok then print("[germanSide] an American strike: " .. tostring(err)) end
end

local function mission()
    local m = type(player) == "table" and player.gameState == 0 and W.on() and W.mission()
    return m and m.clock and m or nil
end

-- ---------------------------------------------------------------- the tent and who is in it
-- its floor is what the game looks for (inHQTent); a tent blown up has none
local function floor(tent)
    for _, f in ipairs(player.groundType) do
        if f.name == "wood" and f.cover == 15 and f.cheeseID == tent.cheeseID then return f end
    end
end

function H.at(x, y)
    for _, b in ipairs(player.buildings) do
        if b.name == "tent" then
            local f = floor(b)
            if f and x > f.x - 12 and x < f.x + f.width + 12 and y > f.y - 12 and y < f.y + f.length + 12 then return b end
        end
    end
end

-- (gsSchmidt: the Volkssturm's neighbour who sits in the tent for it, script_doctrineVolks.lua)
-- (in co-op only his own men are a player's: script_doctrineCoop.lua)
local function mine(d)
    if d.gsSchmidt then return d.dead ~= 1 and (not W.ctx or d.gsSchmidt == true or d.gsSchmidt == W.ctx.seat) end
    return G.doctrine.mine(d) and d.dead ~= 1 and (tonumber(d.health) or 0) > 10
end
local function within(d, f) return d.x > f.x and d.x < f.x + f.width and d.y > f.y and d.y < f.y + f.length end

function H.state(tent)
    local f = floor(tent)
    if not f then return nil, "It is blown up" end
    local best, busy
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and within(d, f) then
            if (tonumber(d.callID) or 0) > 0 then busy = d
            elseif not best or d.spec == "comms" and best.spec ~= "comms" or (d.spec == "comms") == (best.spec == "comms") and (d.xp or 0) > (best.xp or 0) then best = d end
        end
    end
    if busy then return nil, "On the line..." end
    if not best then return nil, "Put a man inside to call" end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead ~= 1 and (tonumber(d.health) or 0) > 10 and math.sqrt((d.x - tent.x) ^ 2 + (d.y - tent.y) ^ 2) < C.near then
            return nil, "Drive them off first"
        end
    end
    return best
end

function H.wait(i)
    local m, c = mission(), H.list()[i]
    local at = m and type(m.hqCalls) == "table" and m.hqCalls[key(c)] or 0
    local left = at - (tonumber(player.missionTime) or 0)
    if c.shared and W.unitOf().roles.comms then left = math.max(left, tonumber(player[c.shared]) or 0) end -- (a radio man has just had the same plane)
    return math.max(0, math.ceil(left))
end

-- the chance of a try; nil: as the game has it
function G.callChance(soldier)
    if type(soldier) ~= "table" or not mission() or not mine(soldier) or not inHQ(soldier) then return nil end
    local sure = W.knows("GOOD LINE") or W.knows("THEIR TELEPHONE") or W.knows("GOOD ENGLISH") -- (the doctrine: Volkssturm, SS, Brandenburgers)
    return math.max(sure and 101 or C.chance, tonumber(soldier.xp) or 0)
end
-- what the game adds for it to the experience it goes by (ai.lua ~6130, qm.toml germanSide-callChance)
function G.callBonus(soldier)
    local chance, more = G.callChance(soldier), 0
    if G.doctrineKit and type(soldier) == "table" and mission() and mine(soldier) then for _, fn in ipairs(G.doctrineKit.sure) do more = more + (fn(soldier) or 0) end end
    return (chance and chance - (tonumber(soldier.xp) or 0) or 0) + more
end

-- ---------------------------------------------------------------- a call
local pending = {} -- { man, call }: its spot is still to be clicked; by player ("" in a war alone)
local function whose() return W.ctx and W.ctx.seat or "" end

local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then pcall(function() s:clone():play() end) end
end

function H.call(i, tent)
    local c, man, why = H.list()[i], H.state(tent)
    if not c then return false end
    if man and H.wait(i) > 0 then man, why = nil, "Not again yet" end
    if man and (tonumber(mousePrompt) or 0) ~= 0 then man, why = nil, "Finish the other order first" end
    if not man then
        sound("poop")
        if why then anounceStuff(why) end
        return false
    end
    if not c.prompt then
        man.callID, man.callx, man.cally, man.gsHqCall = c.id, man.x, man.y, key(c)
        sound("buffSound")
        return true
    end
    pending[whose()] = { man = man, call = c }
    mousePrompt, mousePrompter, mousePromptLock = c.prompt, man.id, 1
    anounceStuff("Click where it should land")
    return true
end

-- The click has given him the game's own call for that prompt: ours takes its place. Before the game's soldiers act.
local function take()
    local p = pending[whose()]
    if not p then return end
    local man = p.man
    if (tonumber(man.callID) or 0) > 0 then
        man.callID, man.gsHqCall = p.call.id, key(p.call)
        pending[whose()] = nil
    elseif (tonumber(G.doctrine.prompt()) or 0) == 0 then
        pending[whose()] = nil -- (another order instead)
    end
end
H.take = take

-- the tent a call is made from: the one whose list is open here, or, for a teammate's click that the host carries out, the one with a man of his in it
function H.from()
    if not (W.ctx and G.doctrine.co.remote()) then return H.open end
    local best, far
    for _, b in ipairs(player.buildings) do
        if b.name == "tent" and floor(b) then
            local d = math.abs(b.x - player.screenx - 640) + (H.state(b) and 0 or 1e5)
            if not best or d < far then best, far = b, d end
        end
    end
    return best
end

-- it is through (asked in front of the game's own calls: qm.toml germanSide-radioCalls)
local plainRadioCall = G.radioCall
function G.radioCall(soldier, ...)
    local m = type(soldier) == "table" and soldier.gsHqCall and mission()
    if m then
        local call
        for _, c in ipairs(H.list()) do if key(c) == soldier.gsHqCall and c.id == soldier.callID then call = c end end
        soldier.gsHqCall = nil
        if call then
            m.hqCalls = type(m.hqCalls) == "table" and m.hqCalls or {}
            -- (the Volkssturm's doctrine: OLD TELEPHONE waits a quarter less, SECOND TELEPHONE only after every second call; the SS's OPEN LINE: half)
            m.hqTwice = type(m.hqTwice) == "table" and m.hqTwice or {}
            local second = W.knows("SECOND TELEPHONE") and not m.hqTwice[key(call)]
            m.hqTwice[key(call)] = second or nil
            m.hqCalls[key(call)] = (tonumber(player.missionTime) or 0) + (second and 0 or call.wait * (W.knows("OPEN LINE") and 0.5 or W.knows("OLD TELEPHONE") and 0.75 or 1))
            if not call.run then return false end -- (the game's own does the rest)
            if call.plane and randNbr(100) <= (tonumber(player.bcModAxisNoAir) or 0) then
                later("bcNoAirTell", 2, player.screenx + 500, 350)
            else
                theirs(call.run, tonumber(soldier.callx) or soldier.x, tonumber(soldier.cally) or soldier.y)
            end
            return true
        end
    end
    if plainRadioCall then return plainRadioCall(soldier, ...) end
end

-- ---------------------------------------------------------------- the icons over the tent
-- A row of round buttons, as the command abilities are, and the game's own words at the mouse (owner, 2026-12-27, about a panel with a
-- head line, names and clocks: "a simpler design ... instead of that AI-ish design. It would also take less space ... right-click and it
-- just shows the buttons and you hover over it and it shows the ... tooltip")
local g = love.graphics
local STEP, SIZE = 46, 40
local function clock(s) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end

-- a call's picture: ours, or the game's file (its global wears a German one while you play this side)
local files = {}
local function picture(c)
    if not c.file then return G.icon(c.icon), true end
    if files[c.file] == nil then
        local ok, img = pcall(g.newImage, c.file .. ".png")
        files[c.file] = ok and img or false
    end
    return files[c.file], false
end
H.picture = picture
-- (screen coordinates: the row's place above the tent, below it when the tent is at the top of the screen)
function H.box()
    local w = (#H.list() - 1) * STEP + SIZE + 8
    local x = math.max(8, math.min(1272 - w, H.open.x - player.screenx - w / 2))
    local y = H.open.y - player.screeny - 112
    if y < 40 then y = H.open.y - player.screeny + 62 end
    return x, math.min(600, y), w, SIZE + 8
end
function H.row(i)
    local x, y = H.box()
    return x + 4 + (i - 1) * STEP, y + 4, SIZE, SIZE
end
-- the words under the mouse, as an ability's: its name; in red with why it can't be called now
function H.words(i, tent)
    local c = H.list()[i]
    local name = c.name:gsub("(%a)(%a*)", function(a, b) return a .. b:lower() end)
    local man, why = H.state(tent)
    if not man then return name .. ": " .. why:sub(1, 1):lower() .. why:sub(2), true end
    local wait = H.wait(i)
    if wait > 0 then return name .. ": " .. clock(wait), true end
    return name, false
end
local function on(x, y, w, h, mx, my) return mx >= x and mx < x + w and my >= y and my < y + h end

local function shut() H.open = nil end
local function stillThere()
    if not H.open then return false end
    local sx = H.open.x - player.screenx
    if not mission() or not floor(H.open) or sx < -80 or sx > 1360 then shut() return false end
    return true
end

for i = 1, math.max(#C.calls, #C.american) do
    _G["gsHqCall" .. i .. "Button"] = function()
        buttoned = 1
        G.doctrine.ui(function()
            local tent = H.from()
            if tent and H.call(i, tent) and tent == H.open then shut() end
        end)
    end
end
function gsHqListButton() buttoned = 1 end -- (a click on it that hits no call)

local function hqButtons()
    if W.ctx and G.doctrine.co.remote() then -- (the host carries out a teammate's click: all he could press are there)
        for i = 1, #H.list() do buttons[#buttons + 1] = Button.new(-1e6, -1e6, 1, 1, "gsHqCall" .. i, "active", true, "") end
        return
    end
    if not stillThere() or buttons.gsHq then return end -- (the game makes them anew 20 times a second)
    buttons.gsHq = true
    local mx, my = love.mouse.getPosition()
    local x, y, w, h = H.box()
    if on(x, y, w, h, mx, my) then -- (nobody under it is clicked)
        for i = #buttons, 1, -1 do
            local o = buttons[i]
            local ox, oy = mx + player.screenx - o.X, my + player.screeny - o.Y
            if ox >= 0 and oy >= 0 and ox <= o.width and oy <= o.height then table.remove(buttons, i) end
        end
        mouseOverText, activeButton = "", 1 -- (in a gap: nothing; on an icon, its words below)
    end
    for i, c in ipairs(H.list()) do
        H.picture(c) -- (made now, not while the battle is drawn)
        local rx, ry, rw, rh = H.row(i)
        local words, red = H.words(i, H.open)
        G.tips = G.tips or {}
        G.tips[words] = red -- (script_doctrinePage.lua turns the game's words red)
        if on(rx, ry, rw, rh, mx, my) then mouseOverText = words end
        buttons[#buttons + 1] = Button.new(rx + player.screenx, ry + player.screeny, rw, rh, "gsHqCall" .. i, "active", true, words)
    end
end
local vanillaButtonEngine = buttonEngine
function buttonEngine(...)
    local results = { vanillaButtonEngine(...) }
    G.doctrine.ui(hqButtons)
    return unpack(results)
end

-- ---------------------------------------------------------------- the right click
-- One of your men under the mouse comes first: his own menu, as ever.
local function manAt(x, y)
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and math.abs(d.x - x) < 14 and math.abs(d.y - y) < 14 then return d end
    end
end

-- true: it was a tent's, and nobody else's any more
local function release(x, y, button)
    if not mission() or G.paused() then return false end
    local wx, wy = x + player.screenx, y + player.screeny
    -- (a portrait being dragged, not mouseOverIconId: that stays set after the mouse was over one, until the game's own release clears it, and a
    -- co-op teammate's window has none. One look at a portrait and the HQ was dead for them, until 2026-12-29)
    if button == 2 and (tonumber(dragingIcon) or 0) == 0 and (tonumber(mousePrompt) or 0) == 0 and not manAt(wx, wy) then
        local tent = H.at(wx, wy)
        if tent then
            H.open = H.open ~= tent and tent or nil
            specDisplay, skillDisplay, abilityDisplay, specID = 0, 0, 0, -99 -- (a man's menu that was open)
            buttoned, dragingIcon, mousePromptLock, selecting = 0, 0, 0, false -- (what the game's release resets)
            mouseOverIconId, mouseDropIconId = 0, 0
            sound("mapClick")
            return true
        end
    end
    if H.open then
        local bx, by, bw, bh = H.box()
        if not on(bx, by, bw, bh, x, y) then shut() end -- (a click elsewhere)
    end
    return false
end
function H.release(...) return G.doctrine.ui(release, ...) end -- (a co-op teammate's window asks it itself: script_doctrineCoop.lua)
local function wrapRelease(nextHandler)
    return function(x, y, button, ...)
        if H.release(x, y, button) then return end
        return nextHandler(x, y, button, ...)
    end
end
H.wrapRelease = wrapRelease -- (for the tests)

-- behind QuarterMaster's input handler when it is in front (script_build.lua does the same)
local function wrapInput(name, make)
    local qm = rawget(_G, "QM")
    local input = type(qm) == "table" and rawget(qm, "Input")
    if type(input) == "table" and input.handleMouseReleased ~= nil and love[name] == input.handleMouseReleased then
        input.origMouseReleased = make(input.origMouseReleased)
        return
    end
    love[name] = make(love[name])
end
if type(love.mousereleased) == "function" then wrapInput("mousereleased", wrapRelease) end

-- ---------------------------------------------------------------- drawing it
-- (a call's picture as an ability's: the game's own are round already, ours get a disc; faint: not now)
local function icon(c, x, y, ready)
    local img, ours = picture(c)
    if not img then return end
    local size = ours and 32 or 41.4
    if ours then
        g.setColor(0.05, 0.05, 0.04, 0.9) g.circle("fill", x, y, 21, 32)
        g.setColor(0.72, 0.62, 0.36, ready and 1 or 0.35) g.setLineWidth(1.5) g.circle("line", x, y, 21, 32)
    end
    local s, a = size / math.max(img:getDimensions()), ready and 1 or (ours and 0.35 or 50 / 255)
    if ours then g.setBlendMode("alpha", "premultiplied") g.setColor(a, a, a, a) else g.setColor(1, 1, 1, a) end
    g.draw(img, x, y, 0, s, s, img:getWidth() / 2, img:getHeight() / 2)
    g.setBlendMode("alpha")
end

-- called where the game draws its abilities, under the words at the mouse (script_doctrinePage.lua)
local function drawRow()
    if not mission() or not stillThere() then return end
    g.push("all") -- (the game has the picture moved by the camera there)
    g.translate(player.screenx, player.screeny)
    local ok, err = pcall(function()
        local man = H.state(H.open)
        for i, c in ipairs(H.list()) do
            local rx, ry = H.row(i)
            icon(c, rx + SIZE / 2, ry + SIZE / 2, man ~= nil and H.wait(i) == 0)
        end
    end)
    g.pop()
    if not ok then print("[germanSide] the HQ's calls: " .. tostring(err)) end
end
function H.draw() return G.doctrine.ui(drawRow) end

-- the line over a tent under the mouse, in the game's letters
local function hint()
    if not mission() or H.open or (tonumber(mousePrompt) or 0) ~= 0 then return end
    local mx, my = love.mouse.getPosition()
    local tent = H.at(mx + player.screenx, my + player.screeny)
    if not tent or manAt(mx + player.screenx, my + player.screeny) then return end
    g.push("all")
    g.setFont(nonoFont)
    setPrintWithColor((H.american() and "US HQ" or "HQ") .. ": right click to call", { 255, 255, 255, 255 }, tent.x - 150, tent.y - 92, 300, "center")
    g.pop()
end
local vanillaDrawState0 = drawState0
function drawState0(...)
    local results = { vanillaDrawState0(...) }
    G.doctrine.ui(hint)
    return unpack(results)
end

-- ---------------------------------------------------------------- the clock
function H.second(m)
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and d.gsHqCall and (tonumber(d.callID) or 0) == 0 then d.gsHqCall = nil end -- (cancelled: he walked out)
        if not m.hqTold and mine(d) and inHQTent(d) then -- (once a mission)
            m.hqTold = true
            anounceStuff(H.american() and "Their radio still works. Right click the HQ!" or "Right click the HQ to call support")
        end
    end
end
local lastTime
local vanillaUpdate = love.update
function love.update(...)
    if not G.doctrine.coop() then -- (co-op: script_doctrineCoop.lua, for everybody in turn)
        if mission() then take() else pending = {} if H.open then shut() end end
    end
    local results = { vanillaUpdate(...) }
    local m = mission()
    if m and player.missionTime ~= lastTime then
        lastTime = player.missionTime
        H.second(m)
    end
    return unpack(results)
end

-- the briefing's line for a unit without a radio man, or nil (script_warPages.lua)
function H.brief(unit)
    if unit.roles.comms then return nil end
    return unit.hq == "own" and "Your HQ tent stands near your start. With a man in it, right click it to call support."
        or unit.hq == "us" and "Take an American HQ, put a man in it and right click it: their own planes and guns will fire on them."
        or "If you find an HQ tent, put a man in it and right click it to call support."
end

return H
