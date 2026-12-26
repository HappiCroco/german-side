-- =========================================================
-- germanSide: two orders of our own on the command menu (owner, 2026-12-26), in our row above it like the build bar's:
-- 1. "Stellung beziehen!", 1 TP: everybody takes a place in the cover near him (script_positions.lua).
-- 2. "Waffenausgabe", 10 TP ("spread armory"): every man of yours who still has the plain rifle he came with may get a better gun, and
--    your officer's rank decides how likely and how good ("the higher the rank, it becomes more stronger"). A man who came with
--    something better, or was bought it, keeps it and gets nothing ("that's already a 3 TP benefit because he already spawned
--    with it"); machine gunners, snipers and the others whose gun is their job have none of these rifles.
--    What it is worth, at the gun menu's prices (MP 40 1 TP, StG 44 3; tests/orders): a Leutnant about 0.9 TP a man, a Major 1.3, a
--    Generalfeldmarschall 2.5. So 10 TP pay from about 11 plain rifles with a Leutnant, 8 with a Major, 4 with the Marschall (owner: "when
--    you're above 10 men, it starts getting super cheaper").
-- Classic on the German side, not the paradrop or trench modes. In co-op each player arms and sends his own men, with his own TP.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.ARMORY = {
    cost = 10,
    plain = { k98 = true, g98 = true },     -- (the Kar98k and the older Gewehr 98)
    keeps = { sniper = true, gunner = true }, -- (a sniper starts with a Gewehr 98: that one is his job)
    chance = 50, chancePerRank = 5,         -- % each man has of a better gun; no officer counts as rank 0
    good = 20, goodPerRank = 2.5,           -- % of those guns that are of the second kind
    best = 0, bestPerRank = 4.5,            -- ... and of the third; the rest are the first
    guns = { { "mp40", "mp40", "m38" }, { "mp41", "svt40", "g43", "g43" }, { "stg44", "stg44", "fg42" } },
    names = { mp40 = "MP 40", m38 = "Beretta 38", mp41 = "MP 41", svt40 = "SVT-40", g43 = "Gewehr 43", stg44 = "StG 44", fg42 = "FG 42" },
}

local function on() return G.ownReinforcements and G.ownReinforcements() and type(player.deployedTroops) == "table" end
local function menuOpen() return on() and mnb2MenuDisplay == 2 and player.gameState == 0 end

local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then s:clone():play() end
end

-- ---------------------------------------------------------------- whose men
-- In co-op every player commands the men who are his; whose order this is: the player's on whose window we are, or, while the host
-- carries out a teammate's click, that teammate's (his wallet is in then)
local function seat()
    local coop = rawget(_G, "mnbCoop")
    local squad, wallet = type(coop) == "table" and coop.squad, type(coop) == "table" and coop.wallet
    if not (type(squad) == "table" and type(squad.ownerOf) == "function") then return nil end
    if type(coop.battle) == "table" and coop.battle.viewing then return type(squad.mySeat) == "function" and squad.mySeat() or nil, squad end
    if type(wallet) == "table" and type(wallet.active) == "function" and wallet.active() then
        return type(wallet.seat) == "function" and wallet.seat() or 1, squad
    end
end

-- a man of yours who can take an order
function G.mine(d)
    if not (type(d) == "table" and d.faction == "allied" and d.playerControlled == 1 and (d.dead or 0) == 0
        and (tonumber(d.health) or 0) > 10 and type(d.x) == "number") then return false end
    local s, squad = seat()
    return s == nil or squad.ownerOf(d) == s
end

-- ---------------------------------------------------------------- the armory
-- your best officer's rank, 1 (Leutnant) to 11, two higher in the Herrenhaus; 0 without one
function G.armoryRank()
    local best = 0
    for _, d in ipairs(player.deployedTroops) do
        if d.spec == "officer" and G.mine(d) then best = math.max(best, math.min(11, tonumber(d.germRank) or 1)) end
    end
    return best
end

-- % of a better gun, then % of the first, second and third kind among those
function G.armoryOdds(rank)
    local A = G.ARMORY
    local best = math.min(100, A.best + A.bestPerRank * rank)
    local good = math.min(100 - best, A.good + A.goodPerRank * rank)
    return math.min(100, A.chance + A.chancePerRank * rank), 100 - good - best, good, best
end

-- who still has the plain rifle (one just recruited still holds the US gun it is made from: script_weapons.lua)
function G.plainRifles()
    local list = {}
    for _, d in ipairs(player.deployedTroops) do
        local tag = type(d.weapon) == "table" and d.weapon.tag
        if tag and not G.ARMORY.keeps[d.spec] and G.mine(d) and G.ARMORY.plain[G.ownGun and G.ownGun(tag) or tag] then list[#list + 1] = d end
    end
    return list
end

-- hands them out: how many men got one, of how many
function G.handOutGuns()
    local A, list = G.ARMORY, G.plainRifles()
    local chance, _, good, best = G.armoryOdds(G.armoryRank())
    local n = 0
    for _, d in ipairs(list) do
        if randNbr(1000) <= chance * 10 then
            local roll = randNbr(1000)
            local kind = roll <= best * 10 and 3 or roll <= (best + good) * 10 and 2 or 1
            local gun = A.guns[kind][randNbr(#A.guns[kind])]
            weaponCreator(d.weapon, gun)
            if floatyText then floatyText(d, A.names[gun] .. "!") end
            n = n + 1
        end
    end
    return n, #list
end

-- ---------------------------------------------------------------- the two orders
local function refuse(text)
    if anounceStuff then anounceStuff(text) end
    sound("poop")
end

G.MY_ORDERS = {
    { label = "gsOrder_positions", cost = G.POSITIONS.cost, icon = "trenchIcon",
      tip = "Stellung beziehen!: every man takes a place in the cover near him [1tp]",
      run = function(pay)
          local _, n = G.positionPlan()
          if n == 0 then return refuse("Nobody needs a place, or there is no cover near them.") end
          pay()
          G.takePositions()
          sound("buffSound")
          if anounceStuff then anounceStuff("Stellung beziehen! " .. n .. (n == 1 and " man takes cover." or " men take cover.")) end
      end },
    { label = "gsOrder_armory", cost = G.ARMORY.cost, gun = "side_stg44",
      tip = "Waffenausgabe: men with the plain rifle may get a better gun, by your officer's rank [10tp]",
      now = function() -- (what it would do this moment)
          local rank = G.armoryRank()
          return ("Waffenausgabe: %d men with the plain rifle, %d%% each to get a better gun (%s) [10tp]"):format(#G.plainRifles(), G.armoryOdds(rank),
              rank > 0 and G.OWN_OFFICER_RANKS and G.OWN_OFFICER_RANKS[rank] or "no officer")
      end,
      run = function(pay)
          if #G.plainRifles() == 0 then return refuse("Nobody here has the plain rifle any more.") end
          pay()
          local n, of = G.handOutGuns()
          sound("weaponInspect" .. randNbr(5))
          sound("buffSound")
          if anounceStuff then anounceStuff(("Waffenausgabe: %d of %d men got a better gun."):format(n, of)) end
      end },
}

for _, o in ipairs(G.MY_ORDERS) do
    _G[o.label .. "Button"] = function()
        if on() then
            if (tonumber(player.tp) or 0) < o.cost then
                if noTp then noTp() end
            else o.run(function() G.spendTP(o.cost) end) end
        end
        buttoned, mnb2MenuDisplay, justClicked = 1, 0, 1
    end
end

-- ---------------------------------------------------------------- the buttons
-- on modLibrary's shared second row (happiTweaks), else on our own in the same place, as script_horseCart.lua does
local ROW_Y, FIRST_X, STEP = 610, 1160, 50
local lib = rawget(_G, "modLibrary")
local useLibrary = type(lib) == "table" and type(lib.AddClassicButton) == "function" and type(lib.DefineVisualPreset) == "function"
G.MORE_TIPS = G.MORE_TIPS or {}

local function isPicture(v) return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable") end

if useLibrary then
    for _, o in ipairs(G.MY_ORDERS) do
        local slot = { rot = 0, size = 41.4 }
        setmetatable(slot, { __index = function(t, k)
            if k ~= "img" then return nil end
            local ok, pic = pcall(function() return o.icon and rawget(_G, o.icon) or o.gun and G.pictureIcon and G.pictureIcon(o.gun) end)
            if ok and pic then rawset(t, "img", pic) end
            return ok and pic or nil
        end })
        lib.DefineVisualPreset("germanSide_" .. o.label, { icons = { slot } })
        lib.AddClassicButton { label = o.label, tooltip = o.tip, menu = 2, visual = "germanSide_" .. o.label, enabled = menuOpen }
        G.MORE_TIPS[o.tip] = true
    end
end

function G.orderButtons()
    if useLibrary or not menuOpen() or type(buttons) ~= "table" then return end
    for i, o in ipairs(G.MY_ORDERS) do
        local tip = o.now and o.now() or o.tip
        if o.shown then G.MORE_TIPS[o.shown] = nil end
        o.shown = tip
        G.MORE_TIPS[tip] = true
        buttons[#buttons + 1] = Button.new(FIRST_X - (i - 1) * STEP + player.screenx - 23, ROW_Y + player.screeny - 23, 40, 40, o.label, "active", true, tip)
    end
end

local plainButtons = G.reinfButtons -- (called from the game's button pass: qm.toml germanSide-reinfButtons)
function G.reinfButtons(...)
    G.orderButtons()
    return plainButtons(...)
end

local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    local results = { vanillaDisplayMNB2(...) }
    if not useLibrary and menuOpen() then
        local lg = love.graphics
        lg.setColor(1, 1, 1, 1)
        for i, o in ipairs(G.MY_ORDERS) do
            local x = FIRST_X - (i - 1) * STEP + player.screenx
            if o.gun and isPicture(rawget(_G, "whiteCircle")) and isPicture(rawget(_G, o.gun)) then -- (as the gun menu draws its guns: mnb2.lua ~1598)
                lg.draw(whiteCircle, x, ROW_Y, 0, 0.9, 0.9, whiteCircle:getWidth() / 2, whiteCircle:getHeight() / 2)
                lg.draw(_G[o.gun], x, ROW_Y, math.rad(45), 0.9, 0.9, 60, 45)
            elseif o.icon and isPicture(rawget(_G, o.icon)) then
                local pic = _G[o.icon]
                lg.draw(pic, x, ROW_Y, 0, 0.9, 0.9, pic:getWidth() / 2, pic:getHeight() / 2)
            end
        end
    end
    return unpack(results)
end

return G
