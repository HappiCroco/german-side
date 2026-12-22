-- =========================================================
-- germanSide: the side switch (step 13a)
-- The side you play in Classic: U.S. Army (the game as it is) or Wehrmacht (this mod).
-- G.active() follows it. Game 1.0 rebuilt the main menu, so for now the switch is the
-- "Play Classic as" option on QuarterMaster's Settings page (German Side); where it goes in
-- the game's own menu is Croco's call. The main-menu buttons below (G.BOX, G.drawMenu) are
-- kept for that and for the co-op's Multiplayer page, but nothing draws them on 1.0.
--
-- Each side has its own Classic career. Both live in the game's own Classic save,
-- saveMNB2.lua, the only kind of file QuarterMaster's save slots and backups carry:
-- the side last played is the save itself (player.gsSide) and the other rides inside
-- it (player.gsOther). Opening Classic loads the save (1.0: ProfileStore.load in
-- trenchMenu.lua), and G.pickClassicSide puts the chosen side on top as it loads.
-- Every write goes through the game's ProfileStore (its backups and save count).
--
-- The main menu's profile (saveMNB3.lua) keeps a copy of the Classic numbers its
-- Career page shows and hands back to Classic (best wave, Classic rank and XP, the
-- Classic ribbons, VC, para and trench numbers: postMNB2Mission / menu_classicButton).
-- Switching sides trades that copy for the other side's (player.gsMirror), so it
-- always belongs to the chosen side. The choice itself is player.gsWantSide there.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- The game stops its battle while paused by not calling its own update; love.update still runs, and
-- with it everything of ours behind it. What keeps time or speaks asks this first (a player,
-- 2026-12-22: "my volkssturm officer just yelled at me through the pause screen").
function G.paused()
    return (tonumber(rawget(_G, "pause")) or 0) ~= 0
end

G.SIDES = {
    us = { name = "U.S. Army", tip = "Play Classic as the U.S. Army: the game as it is" },
    german = { name = "Wehrmacht", tip = "Play Classic as the Germans: their own career" },
}

-- The Classic numbers the menu profile copies (postMNB2Mission, menu_classicButton),
-- with the value a new profile starts at (newProfile). The Classic ribbons
-- (isMNB2Rib) travel with them.
G.MIRROR = {
    maxWave = 0, mnb2Experience = 0, mnb2Rank = 1, mnb2LeftOverTp = 0, wings = 0,
    mnb2VCWave = false, mnb2vcGames = 0, mnb2vcDeploy = 0, paraFight = 0, paraChallengeCredit = 0,
    trenchModeXP = 0, trenchModeXPGain = 0, trenchModeRank = 1, trenchModeStrike = 0,
    trenchAxisKills = 0, trenchCurrentCasualty = 0, trenchModeDeploy = 0, trenchEnemyDeploy = 0,
    trenchShowReward = 0, trenchKillCard = 0, trenchAttrition = 0, trenchEnemyControl = 0,
    trenchPlayerControl = 0, trenchIdCounter = 0, showAttrition = 0,
    abilityPreShop = "table", trenchSkill = "copy",
    gsOfficerRibs = "table", -- the officers' ribbons (script_ribbons.lua): a side's own
}

local function deepCopy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local out = {}
    seen[v] = out
    for k, x in pairs(v) do out[deepCopy(k, seen)] = deepCopy(x, seen) end
    return out
end

local function classicRibbon(r)
    return type(isMNB2Rib) == "function" and type(r) == "number" and isMNB2Rib(r)
end

-- The side the main menu has chosen for Classic.
function G.chosenSide()
    local side = type(player) == "table" and player.gsWantSide
    return G.SIDES[side] and side or "us"
end

-- The numbers a side starts with when it has never been played.
local function freshMirror(p)
    local m = {}
    for k, start in pairs(G.MIRROR) do
        if start == "table" then m[k] = {}
        elseif start == "copy" then m[k] = deepCopy(p[k])
        elseif start ~= false then m[k] = start end
    end
    m.ribs = {}
    return m
end

-- Trade the menu profile's Classic numbers and ribbons for the other side's.
function G.tradeMirror(p)
    local other = type(p.gsMirror) == "table" and p.gsMirror or freshMirror(p)
    local mine = {}
    for k in pairs(G.MIRROR) do
        mine[k] = p[k]
        p[k] = other[k]
    end
    local kept, classic = {}, {}
    for _, r in ipairs(type(p.ribs) == "table" and p.ribs or {}) do
        if classicRibbon(r) then classic[#classic + 1] = r else kept[#kept + 1] = r end
    end
    for _, r in ipairs(type(other.ribs) == "table" and other.ribs or {}) do kept[#kept + 1] = r end
    mine.ribs = classic
    p.ribs = kept
    p.gsMirror = mine
end

-- (1.0: the game's own save store, so its .pending/.bak copies and save count stay right)
local function writeSave(name, t)
    return ProfileStore.save(name, t)
end

local function click()
    local s = _G["weaponInspect" .. (randNbr and randNbr(5) or 1)]
    if s and s.clone then s:clone():play() end
end

-- The switch (quiet: from QuarterMaster's Settings page, which clicks itself).
function G.choose(side, quiet)
    if not G.SIDES[side] or type(player) ~= "table" or player.gameType == 1 then return end
    if not quiet then click() end
    G.menuSide = side
    if G.chosenSide() == side then return end
    G.tradeMirror(player)
    player.gsWantSide = side
    -- the best wave the game hands to the next Classic load (menu_classicButton)
    mnb3Tomnb2_maxWave = player.maxWave
    writeSave("saveMNB3.lua", player)
end

function germanSideUsButton() G.choose("us") end
function germanSideGermanButton() G.choose("german") end

-- Where the two buttons sit: top left, above the campaign line (the title is right of x 500).
G.BOX = { us = { 50, 40, 200, 56 }, german = { 265, 40, 200, 56 } }

function G.registerMenuButtons()
    if menuPage ~= 1 or type(buttons) ~= "table" or not Button then return end
    for side, label in pairs({ us = "germanSideUs", german = "germanSideGerman" }) do
        local b = G.BOX[side]
        buttons[#buttons + 1] = Button.new(b[1], b[2], b[3], b[4], label, "active", true, G.SIDES[side].tip)
    end
end

-- ---------------------------------------------------------------- drawing
local RED = { 101, 24, 24 }

local function rgb(c, a) return { love.math.colorFromBytes(c[1], c[2], c[3], a) } end

local starTriangles
local function star(cx, cy, r)
    if not starTriangles then
        local pts = {}
        for i = 0, 9 do
            local a = -math.pi / 2 + i * math.pi / 5
            local d = (i % 2 == 0) and 1 or 0.382
            pts[#pts + 1] = math.cos(a) * d
            pts[#pts + 1] = math.sin(a) * d
        end
        starTriangles = love.math.triangulate(pts)
    end
    for _, t in ipairs(starTriangles) do
        love.graphics.polygon("fill", cx + t[1] * r, cy + t[2] * r, cx + t[3] * r, cy + t[4] * r, cx + t[5] * r, cy + t[6] * r)
    end
end

-- the Balkenkreuz: a black cross with white edges, in the button's ink
local function cross(cx, cy, r, ink, paper)
    local w = r * 0.42
    love.graphics.setColor(ink)
    love.graphics.rectangle("fill", cx - w / 2 - 2, cy - r - 2, w + 4, 2 * r + 4)
    love.graphics.rectangle("fill", cx - r - 2, cy - w / 2 - 2, 2 * r + 4, w + 4)
    love.graphics.setColor(paper)
    love.graphics.rectangle("fill", cx - w / 2 - 1, cy - r - 1, w + 2, 2 * r + 2)
    love.graphics.rectangle("fill", cx - r - 1, cy - w / 2 - 1, 2 * r + 2, w + 2)
    love.graphics.setColor(ink)
    love.graphics.rectangle("fill", cx - w / 2, cy - r, w, 2 * r)
    love.graphics.rectangle("fill", cx - r, cy - w / 2, 2 * r, w)
end

-- One side's button: white when it is the chosen one, its emblem, then its name. The co-op's
-- Multiplayer page draws its own pair with this (mnb_coop, coop_lobby.lua), smaller: `label`,
-- `font` and `r` (the emblem's size) are for that.
function G.drawSideButton(side, x, y, w, h, on, hover, a, label, font, r)
    r = r or 16
    local ink = on and rgb(RED, a) or rgb(hover and { 230, 230, 230 } or { 150, 150, 150 }, a)
    if on then
        love.graphics.setColor(rgb({ 255, 255, 255 }, a))
        love.graphics.rectangle("fill", x, y, w, h)
    end
    love.graphics.setColor(ink)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, w, h)
    love.graphics.setLineWidth(1)
    local cx = x + r * 1.9
    if side == "us" then
        star(cx, y + h / 2, r)
    else
        cross(cx, y + h / 2, r - 1, ink, rgb(on and { 255, 255, 255 } or { 30, 30, 30 }, a))
    end
    love.graphics.setColor(ink)
    love.graphics.setFont(font)
    love.graphics.print(label or G.SIDES[side].name, x + math.floor(r * 3.6), y + math.floor(h / 2 - font:getHeight() / 2))
end

-- The co-op mod has one of its own profiles open in place of yours: "campaign", "classic" or nil.
local function coopProfileOpen()
    local c = rawget(_G, "mnbCoop")
    local campaign = type(c) == "table" and c.campaign
    if type(campaign) ~= "table" then return nil end
    if campaign.active == true then return "campaign" end
    return type(campaign.classic) == "table" and campaign.classic.active == true and "classic" or nil
end
G.coopProfileOpen = coopProfileOpen

function G.drawMenu()
    if menuPage ~= 1 or type(player) ~= "table" then return end
    local a = uiFade or 255
    local chosen = G.chosenSide()
    -- what CO-OP CLASSIC puts on the co-op's profile (menu_classicButton below). Coming back from
    -- a co-op page, the main menu can show for a frame with the co-op's profile still in: that
    -- one's side is not your pick.
    if not coopProfileOpen() then G.menuSide = chosen end
    local mx, my = love.mouse.getPosition()
    local font = love.graphics.getFont()
    love.graphics.setFont(nonoFont or font)
    love.graphics.setColor(rgb({ 200, 200, 200 }, a))
    love.graphics.print("Classic: play as", 50, 20)
    for side, b in pairs(G.BOX) do
        local x, y, w, h = b[1], b[2], b[3], b[4]
        local hover = mx > x and mx < x + w and my > y and my < y + h
        G.drawSideButton(side, x, y, w, h, side == chosen, hover, a, nil, bigFont or nonoFont or font)
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(font)
end

-- ---------------------------------------------------------------- Classic careers
-- Opening Classic: remember the menu's choice, the game then swaps the menu profile
-- for the Classic save.
local vanillaClassicButton = menu_classicButton

-- The co-op mod's CO-OP CLASSIC (mnb_coop) puts its own profile in place of yours before it
-- opens Classic (coop_campaign.lua classic.enter), and that profile never saw the switch above.
-- So the side last shown on the main menu (G.menuSide, your own profile's) is put on it, its
-- Classic numbers traded the way the switch trades them: the host picks the side for the team
-- on the main menu, as for a game alone. (Teammates follow the host's battle, whatever theirs.)
-- The co-op gave the game the best wave of the side that profile showed before, to hand to the
-- Classic save (mnb3Tomnb2_maxWave): after the trade it is this side's, as in G.choose.
function menu_classicButton(...)
    if coopProfileOpen() == "classic" and type(player) == "table" and G.menuSide and G.chosenSide() ~= G.menuSide then
        G.tradeMirror(player)
        player.gsWantSide = G.menuSide
        mnb3Tomnb2_maxWave = player.maxWave
    end
    G.pendingSide = G.chosenSide()
    local results = { pcall(vanillaClassicButton, ...) }
    G.pendingSide = nil
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- A career that rode inside the save never went through the game's save upgrades
-- (1.0: ProfileMigrations, run on the save's top career as it loads): run them on it
-- the way the game's ProfileStore does, before it is played.
local function upgraded(p)
    local store = rawget(_G, "ProfileStore")
    if not (store and store.upgrade) then return p end
    local previous = player
    player = p
    p.bloop = 0 -- (as ProfileStore's decode: the menu profile's own is copied in after)
    local ok, err = pcall(store.upgrade, p)
    player = previous
    if not ok then print("[germanSide] the other career's save upgrade failed: " .. tostring(err)) end
    return p
end
G.upgraded = upgraded -- (script_campaign.lua: the campaign that rode inside its save)

-- A side never played: a new Classic career, made as ProfileStore.loadOrNew makes one.
local function newCareer()
    local previous = player
    player = {}
    newProfile()
    local p = player
    player = previous
    upgraded(p)
    p.gameState = 1
    return p
end

-- Put the `want` side's career on top of the Classic save's `p`, the other inside it, and
-- return the top one. A side never played starts new. With no arguments (as before 1.0):
-- the global player and the side menu_classicButton noted.
function G.pickClassicSide(p, want)
    local global = p == nil
    if global then
        p, want = player, G.pendingSide
        G.pendingSide = nil
    end
    want = G.SIDES[want] and want or "us"
    if type(p) ~= "table" then return p end
    local side = G.SIDES[p.gsSide] and p.gsSide or "us"
    p.gsSide = side
    if side == want then return p end
    local other = p.gsOther
    p.gsOther = nil
    other = type(other) == "table" and upgraded(other) or newCareer()
    other.gsOther = p
    other.gsSide = want
    other.gameType = 1
    if global then player = other end
    return other
end

-- 1.0: the game loads the Classic save through ProfileStore (trenchMenu.lua's enter, for the
-- Classic button). While menu_classicButton runs, the career it gets is the chosen side's; a
-- new save (none on disk) is the chosen side's from the start.
local store = rawget(_G, "ProfileStore")
if type(store) == "table" and type(store.load) == "function" then
    local storeLoad, storeLoadOrNew = store.load, store.loadOrNew
    function store.load(slot, ...)
        local results = { storeLoad(slot, ...) }
        if slot == "saveMNB2.lua" and G.pendingSide and type(results[1]) == "table" then
            results[1] = G.pickClassicSide(results[1], G.pendingSide)
        end
        return unpack(results)
    end
    if type(storeLoadOrNew) == "function" then
        function store.loadOrNew(slot, ...)
            local p = storeLoadOrNew(slot, ...)
            if slot == "saveMNB2.lua" and G.pendingSide and type(p) == "table" and p.gsSide == nil then
                p.gsSide = G.pendingSide
            end
            return p
        end
    end
end

-- The career of the side not chosen, as it is on disk (to keep through a reset).
function G.otherCareerOnDisk()
    local top = ProfileStore.load("saveMNB2.lua")
    if type(top) ~= "table" then return nil end
    local chosen = G.chosenSide()
    local topSide = G.SIDES[top.gsSide] and top.gsSide or "us"
    if topSide ~= chosen then
        top.gsOther = nil
        top.gsSide = topSide
        return top
    end
    local other = top.gsOther
    if type(other) ~= "table" then return nil end
    other.gsOther = nil
    other.gsSide = chosen == "us" and "german" or "us"
    other.gameType = 1
    return upgraded(other)
end

-- Options > reset Classic deletes the Classic save: reset only the chosen side's
-- career and keep the other.
local vanillaResetClassic = op_resetClassicButton
function op_resetClassicButton(...)
    local keep = G.otherCareerOnDisk()
    local results = { vanillaResetClassic(...) }
    -- (1.0: a reset that could not clear the save returns false and leaves it as it was)
    if keep and results[1] ~= false then writeSave("saveMNB2.lua", keep) end
    return unpack(results)
end

-- ---------------------------------------------------------------- the switch on QuarterMaster's page
-- "Play Classic as" on QuarterMaster's Settings page (German Side). It has no default: until
-- the player picks a side there, it shows the side the save already has (an old save's
-- Wehrmacht career stays chosen). A pick is applied on the main menu (G.choose: the Career
-- page's numbers are traded and the menu profile saved), never mid-battle.
G.MOD_ID = "german-side"
G.wantedSide = nil -- the side picked on QuarterMaster's page, until the main menu applies it

local function onMainMenu()
    return type(player) == "table" and player.gameType == 0 and player.gameState ~= 0
        and not player.mazocore and not coopProfileOpen()
end

local qm = rawget(_G, "QM")
if type(qm) == "table" and type(qm.Menu) == "table" and type(qm.Menu.registerOption) == "function" then
    qm.Menu.registerOption(G.MOD_ID, "German Side", {
        id = "playClassicAs",
        label = "Play Classic as",
        type = "cycle",
        options = { "us", "german" },
        labels = { G.SIDES.us.name, G.SIDES.german.name },
        description = "The side you play in Classic. Each side keeps its own Classic career.",
        get = function() return G.chosenSide() end,
        set = function(side) if G.SIDES[side] then G.wantedSide = side end end,
    })
end

local vanillaLoveUpdate = love.update
function love.update(...)
    if G.wantedSide and onMainMenu() then
        if G.wantedSide ~= G.chosenSide() then G.choose(G.wantedSide, true) end
        G.wantedSide = nil
    end
    return vanillaLoveUpdate(...)
end
