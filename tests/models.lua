-- Run from the root of the repository: lua5.1 tests/models.lua
-- Runs the real portrait, pet and try-on code with made-up models. As in the game, a model takes
-- a while to load and doesn't load while it is hidden.
local F = dofile("tests/frames.lua")
local DIR = ... or "Components"

local now, waiting = 0, {}
C_Timer = {
    After = function(d, fn) waiting[#waiting + 1] = { at = now + d, fn = fn } end,
    NewTicker = function() return { Cancel = function() end } end,
}
local function wait(seconds)
    local stop = now + seconds
    while true do
        local first
        for i, t in ipairs(waiting) do
            if t.at <= stop and (not first or t.at < waiting[first].at) then first = i end
        end
        if not first then break end
        local t = table.remove(waiting, first)
        now = t.at
        t.fn()
    end
    now = stop
end

local units, load, loads, restricted = {}, {}, 0, false
local NEVER = math.huge
local function Model()
    local m = F()
    m.IsVisible = function(s) return s.shown end
    m.ClearModel = function(s) s.want = nil end
    m.SetUnit = function(s, unit)
        if restricted then error("identity restricted") end
        loads = loads + 1
        s.want = s.shown and { name = units[unit], at = now + (load[units[unit]] or 0.01) } or nil
    end
    m.GetModelFileID = function(s) return s.want and now >= s.want.at and 555 or 0 end
    m.SetFacing = function(s, v) s.facing = v end
    m.Show = function(s)
        if s.shown then return end
        s.shown = true
        if s.scripts.hOnShow then s.scripts.hOnShow(s) end
    end
    m.SetShown = function(s, on) if on then s:Show() else s:Hide() end end
    return m
end
CreateFrame = function(kind) return (kind == "PlayerModel" or kind == "DressUpModel") and Model() or F() end

UnitExists = function(u) return units[u] ~= nil end
UnitIsVisible = function() return true end
UnitName = function() return "Name" end
UnitLevel = function() return 1 end
UnitClass = function() return "Mage", "MAGE" end
UnitIsPlayer = function() return false end
UnitCanAttack = function() return true end
IsInInstance = function() return false end
GetTime = function() return now end
InCombatLockdown = function() return false end
SetPortraitTexture = function() end
CreateColor = function() end
hooksecurefunc = function() end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
Enum = { ItemTryOnReason = { Success = 0, WrongRace = 1, NotEquippable = 2, DataPending = 3 } }
local said
UIErrorsFrame = { AddMessage = function(_, text) said = text end }

local function Nothing() end
local quiet = { __index = function() return Nothing end }
local bars = 0
local canvas = setmetatable({ TEXT = {}, Frame = function() return F() end, Get = Nothing, Texture = Nothing }, quiet)
local api = setmetatable({
    IsSafeNumber = function(v) return type(v) == "number" end,
    IsSafeString = function(v) return type(v) == "string" end,
    IsSafeBool = function(v) return type(v) == "boolean" end,
    SafeBool = function(fn, ...) return fn and fn(...) end,
    SetHealthBar = function() bars = bars + 1 end,
}, quiet)

-- tail is added to the file to reach what it keeps to itself
local function Load(file, tail, extra)
    local module
    local ns = extra or {}
    ns.Canvas, ns.API, ns.Blizzard = canvas, api, setmetatable({}, quiet)
    ns.Icons = setmetatable({}, { __index = function() return {} end })
    ns.GetModule, ns.GetConfig = Nothing, Nothing
    ns.NewModule = function() module = { db = { profile = {} } } return module end
    local f = assert(io.open(DIR .. "/" .. file))
    local text = f:read("*a")
    f:close()
    assert(loadstring(text .. "\n" .. tail, "@" .. file))("GonkastUI", ns)
    return module, ns
end

local uf = Load("UnitFrames/UnitFrames.lua", "M.Test = { Info = UpdateTargetInfo, Paint = PaintPortrait, Event = OnUnitEvent }")
local hud = Load("PlateHUD/PlateHUD.lua", "M.Test = { Pet = BuildPet }")
local _, stage = Load("Character/Stage.lua", "P.Use = function(v) V = v end")
local _, extras = Load("Character/Extras.lua", "X.Use = function(v) V = v end", { CharacterPanel = stage.CharacterPanel })
local P, X = stage.CharacterPanel, extras.CharacterPanel.Extras
P.Repaint = P.Repaint or Nothing

local function Portrait(corner)
    local p = { corner = corner, model = Model(), portrait2D = F(), faction = F() }
    p.portrait2D:Hide()
    return p
end
local function sees(p, want)
    local got = p.portrait2D.shown and "flat" or p.model.shown and p.model:GetModelFileID() > 0 and p.model.want.name or "nothing"
    if got ~= want then error("expected " .. want .. ", got " .. got, 2) end
end

local tests = {}

tests["a slow model is not replaced by what the previous target left pending"] = function()
    load = { A = 0.1, B = 0.3 }
    local p = Portrait(true)
    units.target = "A"
    uf.Test.Paint(p, "target")
    wait(0.45)
    units.target = "B"
    uf.Test.Paint(p, "target")
    wait(5)
    sees(p, "B")
end

tests["a unit without a model gets the flat portrait in every layout"] = function()
    load = { A = NEVER }
    units.target = "A"
    for _, corner in ipairs({ true, false }) do
        local p = Portrait(corner)
        uf.Test.Paint(p, "target")
        wait(5)
        sees(p, "flat")
        units.target = "B"
        uf.Test.Paint(p, "target")
        wait(5)
        sees(p, "B")
        units.target = "A"
    end
end

tests["a new name or level does not load the model again"] = function()
    local p = Portrait(true)
    uf.Test.Event({ player = p }, "UNIT_MODEL_CHANGED", "player")
    assert(loads == 1, loads)
    for _, e in ipairs({ "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_CONNECTION" }) do
        uf.Test.Event({ player = p }, e, "player")
    end
    assert(loads == 1, loads)
    uf.Test.Event({ player = p }, "UNIT_PORTRAIT_UPDATE", "player")
    assert(loads == 2, loads)
end

tests["a restricted target still gets its health"] = function()
    units.target, restricted, bars = "A", true, 0
    local t = Portrait(true)
    t.normal = { health = { bar = F() }, name = F() }
    t.health, t.name = t.normal.health, t.normal.name
    t.hostile, t.friendly = { 1, 0, 0 }, { 0, 1, 0 }
    uf.Test.Info(t)
    assert(bars == 1)
    wait(5)
    sees(t, "flat")
end

local function Pet()
    local b = F()
    b.canvasX, b.canvasY = 0, 0
    local self = {}
    hud.Test.Pet(self, { player = { button = b } })
    return self.pet
end
-- What the fader does with the pet's model
local function fade(pet, hidden)
    pet.model.__gonkFaded = hidden or nil
    if hidden then pet.model:Hide() elseif not pet.model.__gonkFlat then pet.model:Show() end
end

tests["a pet called while the interface is faded gets its model"] = function()
    local pet = Pet()
    fade(pet, true)
    units.pet = "Wolf"
    pet.Update()
    wait(5)
    fade(pet, false)
    wait(5)
    assert(pet.model.shown and pet.model:GetModelFileID() > 0 and not pet.face.shown)
end

tests["a pet without a model gets the flat portrait"] = function()
    load = { Wolf = NEVER }
    local pet = Pet()
    units.pet = "Wolf"
    pet.Update()
    wait(5)
    assert(pet.face.shown and not pet.model.shown)
    units.pet = "Bear"
    pet.Update()
    wait(5)
    assert(pet.model.shown and not pet.face.shown)
end

local function Doll(answers)
    local v = F()
    v.IsVisible = function(s) return s.shown end
    v.model, v.zoom, v.zoomWant = Model(), 0, 0
    v.model.tried = 0
    v.model.TryOn = function(s)
        s.tried = s.tried + 1
        return answers[math.min(s.tried, #answers)]
    end
    v.model.Dress = Nothing
    P.Use(v)
    X.Use(v)
    return v
end

tests["an item the character can't wear is not shown as tried on"] = function()
    local v = Doll({ 1 })
    X.Try("item:1")
    assert(v.trying == nil and said)
end

tests["an item still loading is tried on when it is ready"] = function()
    local v = Doll({ 3, 3, 0 })
    X.Try("item:1")
    assert(v.trying == nil)
    wait(5)
    assert(v.trying == "item:1" and v.model.tried == 3 and not said)
    X.Try("item:1")
    assert(v.trying == nil, "a second click takes it off")
end

tests["an item still loading is forgotten when another is chosen or the outfit changes"] = function()
    local v = Doll({ 3, 0 })
    X.Try("item:1")
    X.Try("item:2")
    wait(5)
    assert(v.trying == "item:2" and v.model.tried == 2)
    v = Doll({ 3, 0 })
    X.Try("item:1")
    P.Dress()
    wait(5)
    assert(v.trying == nil and v.model.tried == 1)
end

tests["the character faces forward when the window opens"] = function()
    local v = Doll({ 0 })
    v.model.turn = 3
    P.OpenStage()
    assert(v.model.facing == 0 and v.model.turn == 0)
end

local failed = 0
for name, test in pairs(tests) do
    now, waiting, units, load, loads, restricted, said = 0, {}, { player = "Me" }, {}, 0, false, nil
    local ok, err = pcall(test)
    print((ok and "ok    " or "FAIL  ") .. name .. (ok and "" or "\n      " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
os.exit(failed == 0 and 0 or 1)
