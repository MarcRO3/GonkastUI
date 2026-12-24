-- Run from the root of the repository: lua5.1 tests/combat.lua
-- Runs the real cast bar, nameplate, action bar and radial menu code with a made-up game.
local F, frames = dofile("tests/frames.lua")
local DIR = ... or "Components"

local failed = 0
local function check(name, ok)
    print((ok and "ok    " or "FAIL  ") .. name)
    if not ok then failed = failed + 1 end
end

local combat = false
InCombatLockdown = function() return combat end
GetTime = function() return 0 end
GetCursorPosition = function() return 0, 0 end
IsInInstance = function() return false end
IsInGroup = function() return false end
LibStub = function() end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
geterrorhandler = function() return print end
C_Timer = { After = function() end }
hooksecurefunc = function(o, k, f)
    local old = o[k]
    o[k] = function(...) old(...) f(...) end
end
CreateFrame = function(_, _, parent)
    local f = F()
    f.parent, f.alpha, f.reg = parent or false, 1, {}
    f.SetParent = function(s, p) s.parent = p end
    f.GetParent = function(s) return s.parent end
    f.SetAlpha = function(s, a) s.alpha = a end
    f.SetIgnoreParentAlpha = function(s, on) s.ignoring = on end
    f.IsForbidden = function() return false end
    f.IsProtected = function() return false end
    f.RegisterEvent = function(s, e) s.reg[e] = true end
    f.RegisterUnitEvent = f.RegisterEvent
    return f
end
UIParent = CreateFrame()

local function fire(event, ...)
    for i = 1, #frames do
        local f = frames[i]
        if f.reg and f.reg[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

local function Load(files, C, export)
    local mod = {}
    C = setmetatable(C, { __index = function() return function() end end })
    C.Root = function()
        local r = F()
        r.GetEffectiveScale = function() return 1 end
        return r
    end
    C.TEXT = { title = 1, small = 1, head = 1, body = 1 }
    C.STATUS_ICONS = {}
    local ns = { Canvas = C, API = { GetMedia = function() end }, Blizzard = {}, db = { global = {}, profile = {} },
        EscClose = function() end, NewModule = function() return mod end, GetModule = function() end }
    for _, f in ipairs({ "Secrets", "Units" }) do assert(loadfile("Core/API/" .. f .. ".lua"))("GonkastUI", ns) end
    for i, path in ipairs(files) do
        local file = assert(io.open(DIR .. "/" .. path))
        local text = file:read("*a")
        file:close()
        assert(loadstring(text .. (i == #files and export or ""), path))("GonkastUI", ns)
    end
    mod.db = { profile = {} }
    return mod, ns
end

local function Art() return F() end

-- Cast bar
do
    local cast, channel, durations
    local lines = {}
    Enum = { StatusBarTimerDirection = { RemainingTime = "drains", ElapsedTime = "fills" } }
    UnitCastingInfo = function() if cast then return "Bolt", "Bolt", 1, 0, 2000, false, "guid", false end end
    UnitChannelInfo = function()
        if channel then return "Breath", "Breath", 1, 0, 3000, false, false, 1, channel == "empowered", channel == "empowered" and 2 or 0 end
    end
    UnitCastingDuration = function() return durations and { kind = "cast" } end
    UnitChannelDuration = function() return durations and { kind = "channel" } end
    UnitEmpoweredChannelDuration = function() return durations and { kind = "empowered" } end
    UnitEmpoweredStagePercentages = function() return { 0.25, 0.25, 0.5 } end
    GetUnitEmpowerHoldAtMaxTime = function() return 1000 end
    local mod = Load({ "CastBar/CastBar.lua" }, {
        Get = function() end, Text = Art,
        Bar = function()
            local h = F()
            h.bar = F()
            h.bar.baseColor = { 1, 1, 0 }
            h.bar.GetReverseFill = function() return false end
            h.bar.SetTimerDuration = function(s, d, _, dir) s.kind, s.dir = d.kind, dir end
            h.bar.SetValue = function(s, v) s.value = v end
            h.bar.SetMinMaxValues = function(s, _, v) s.max = v end
            h.bar.CreateTexture = function()
                local t = F()
                t.SetPoint = function(s, _, _, _, x) s.x = x end
                lines[#lines + 1] = t
                return t
            end
            return h
        end,
    })
    mod.db.profile.castStyle = "bar"
    local c = mod.BuildAlone(F(), "cast", "target")
    local function Lines()
        local out = {}
        for _, t in ipairs(lines) do if t.shown then out[#out + 1] = t.x end end
        return table.concat(out, " ")
    end
    INTERRUPTED = "Interrupted"
    durations = true

    channel = "channel"
    fire("UNIT_SPELLCAST_CHANNEL_START", "target")
    check("a channel empties", c.bar.dir == "drains" and c.bar.kind == "channel" and Lines() == "")
    channel = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "target", "guid", 1, nil)
    check("a channel that ends goes away without a warning", not c.shown and c.spell.text ~= "Interrupted")
    channel = "channel"
    fire("UNIT_SPELLCAST_CHANNEL_START", "target")
    channel = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "target", "guid", 1, "Player-9")
    check("a channel that is cut says Interrupted", c.shown and c.spell.text == "Interrupted")
    c.Stop()

    channel = "empowered"
    fire("UNIT_SPELLCAST_EMPOWER_START", "target")
    check("an empowered spell fills up, with its hold time", c.bar.dir == "fills" and c.bar.kind == "empowered")
    check("an empowered spell marks its stages", Lines() == "25 50")
    channel = nil
    fire("UNIT_SPELLCAST_EMPOWER_STOP", "target", "guid", 1, true, nil)
    check("a released empowered spell goes away with its marks", not c.shown and Lines() == "" and c.spell.text ~= "Interrupted")
    channel = "empowered"
    fire("UNIT_SPELLCAST_EMPOWER_START", "target")
    channel = nil
    fire("UNIT_SPELLCAST_EMPOWER_STOP", "target", "guid", 1, false, "Player-9")
    check("an empowered spell that is cut says Interrupted", c.shown and c.spell.text == "Interrupted" and Lines() == "")
    c.Stop()

    durations, channel = nil, "empowered"
    fire("UNIT_SPELLCAST_EMPOWER_START", "target")
    c.scripts.OnUpdate(c, 1)
    check("without durations it also fills, over 4 seconds", c.bar.max == 4 and c.bar.value == 0)
    channel, cast = nil, true
    fire("UNIT_SPELLCAST_START", "target")
    check("the next spell has no stage marks", c.shown and Lines() == "")
end

-- Nameplates
do
    local hostile, target = false, false
    UnitExists = function() return target end
    UnitCanAttack = function() return hostile end
    UnitIsPlayer = function() return true end
    UnitReaction = function() return 5 end
    UnitGUID = function() return "Player-1" end
    UnitName = function() return "Rival" end
    UnitLevel = function() return 80 end
    UnitHealth = function() return 1 end
    UnitHealthMax = function() return 1 end
    UnitIsDeadOrGhost = function() return false end
    UnitIsUnit = function() return false end
    UnitAffectingCombat = function() return false end
    UnitGroupRolesAssigned = function() return "NONE" end
    UnitFactionGroup = function() end
    UnitClassification = function() end
    GetCVar = function() end
    local plate, uf = CreateFrame(), CreateFrame()
    local cast, widgets = CreateFrame(nil, nil, uf), CreateFrame(nil, nil, uf)
    plate.UnitFrame, uf.parent, plate.__gonk, plate.__gonkPad = uf, plate, false, false
    uf.WidgetContainer, uf.SoftTargetFrame, uf.PlumberQuestIndicator, uf.castBar = widgets, false, false, false
    uf.GetNumChildren = function() return 2 end
    uf.GetChildren = function() return cast, widgets end
    C_NamePlate = {
        GetNamePlateForUnit = function(u) return (u == "nameplate1" or target) and plate or nil end,
        GetNamePlates = function() return {} end,
    }
    local mod = Load({ "NamePlates/NamePlates.lua" }, {
        Get = function() return { x = 0, y = 0, w = 100, h = 10, tex = "t", font = 12 } end,
        Text = Art, Tint = function() end, ClassFill = function() end,
        Image = function(_, name)
            local t = F()
            t.shown = not name:find("selected")
            t.CreateAnimationGroup = false
            return t
        end,
        Bar = function()
            local h = F()
            h.bar, h.text, h.frameTex = F(), F(), false
            return h
        end,
    })
    mod.db.profile.auras = false
    mod:OnEnable()
    target = true
    fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    fire("PLAYER_TARGET_CHANGED")
    local f = plate.__gonk
    check("a friendly target has no border", f.nameOnly and not f.outline.shown)
    hostile = true
    fire("UNIT_FACTION", "nameplate1")
    check("a target that turns hostile gets its border", not f.nameOnly and f.outline.shown)
    check("the game's own bar is put away, its indicators stay", cast.parent ~= uf and widgets.parent == uf and widgets.ignoring == true)
    fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
    check("a plate that goes away is left as it was", cast.parent == uf and widgets.ignoring == false)
end

-- Action bars
do
    local keys = {}
    for i = 1, 8 do keys["ACTIONBUTTON" .. i] = { tostring(i) } end
    for i = 1, 10 do keys["BONUSACTIONBUTTON" .. i] = { "CTRL-" .. i % 10 } end
    keys.BONUSACTIONBUTTON2 = { "CTRL-2", "F2" }
    keys.SHAPESHIFTBUTTON1 = { "CTRL-F1" }
    GetBindingKey = function(b) return unpack(keys[b] or {}) end
    GetBindingAction = function() return "" end
    UnitClass = function() return "Hunter", "HUNTER" end
    RegisterStateDriver = function() end
    local pressed
    ClearOverrideBindings = function() pressed = {} end
    SetOverrideBindingClick = function(_, _, key, name) pressed[key] = name end
    local locked = true
    GetCVarBool = function(name) return name == "lockActionBars" and locked end
    local lab = { RegisterCallback = function() end }
    LibStub = function(name) return name == "LibActionButton-1.0" and lab or nil end
    local mod, ns = Load({ "ActionBars/ButtonArt.lua", "ActionBars/PetBars.lua", "ActionBars/ExtraButtons.lua", "ActionBars/ActionBars.lua" }, {
        BarMode = function() return "stacked" end, Layout = function() return "classic" end,
        Group = F, Get = function() end, Color = function() end,
    }, "\nM.Test = ReassignBindings BuildStacked = function(self) self.bar, self.buttons, self.dots = CreateFrame(), M.made, {} end HideBlizzard = function() end\n")
    LibStub = function() end
    local function Button(name)
        local b = CreateFrame()
        b.at = {}
        b.keyText, b.HotKey, b.__binding = F(), F(), false
        b.GetName = function() return name end
        b.SetAttribute = function(s, k, v) s.at[k] = v end
        return b
    end
    local function Bars(dynamic)
        local s = { dynamic = dynamic, bar = F(), buttons = {}, petButtons = {}, stanceButtons = { Button("Stance1") }, db = { profile = {} } }
        for i = 1, 8 do s.buttons[i] = Button("Action" .. i) end
        for i = 1, 10 do s.petButtons[i] = Button("Pet" .. i) end
        mod.Test(s)
        return s
    end
    local function Honest(s)
        for i, b in ipairs(s.petButtons) do
            local text = b.HotKey.text
            if text ~= "" and pressed[(text:gsub("^c", "CTRL-"))] ~= "Pet" .. i then return false end
        end
        return true
    end
    local s = Bars(false)
    check("paged: every pet button shows its key", Honest(s) and s.petButtons[1].HotKey.text == "c1" and s.petButtons[8].HotKey.text == "c8")
    s = Bars(true)
    check("dynamic: Ctrl + 1 is the bar's", pressed["CTRL-1"] == "Action1")
    check("dynamic: no pet button shows a key that isn't its own", Honest(s) and s.petButtons[1].HotKey.text == "")
    check("dynamic: a pet button shows the other key it has", s.petButtons[2].HotKey.text == "F2")
    check("dynamic: free keys still show", s.petButtons[9].HotKey.text == "c9" and s.stanceButtons[1].keyText.text == "cF1")

    ns.HasSecureSnippets = true
    for _, k in ipairs({ "BuildPetBar", "BuildStanceBar", "SetupExtra", "BuildDismount", "CooldownTicker" }) do
        ns.ActionBarKit[k] = function() end
    end
    local b = Button("Action1")
    b.at.buttonlock = true
    mod.made = { b }
    mod:OnEnable()
    locked = false
    fire("CVAR_UPDATE", "lockActionBars", "0")
    check("unlocking the bars reaches the buttons at once", not b.at.buttonlock)
    combat, locked = true, true
    fire("CVAR_UPDATE", "lockActionBars", "1")
    check("in combat the buttons aren't touched", not b.at.buttonlock)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    check("the lock is applied when combat ends", b.at.buttonlock == true)
end

-- Radial menu
do
    local asked, ids = 0, {}
    for i = 1, 40 do ids[i] = i end
    C_MountJournal = {
        SummonByID = function() end,
        GetMountIDs = function() return ids end,
        GetMountInfoByID = function(i) asked = asked + 1 return "Mount " .. i, i, 1, false, true, 1, false, false, nil, false, true end,
    }
    local mod = Load({ "Radial/Radial.lua" }, { Get = function() end, Color = function() return { 1, 1, 1 } end })
    mod:Open()
    asked = 0
    mod:Go(2)
    local first, last = mod.opts[1].item, mod.pages
    check("Travel reads each mount once", asked == 40 and last > 1)
    asked = 0
    mod:More()
    check("the next page doesn't read them again", asked == 0 and mod.page == 2 and mod.opts[1].item ~= first)
    for _ = 2, last do mod:More() end
    check("after the last page comes the first", mod.page == 1 and mod.opts[1].item == first)
    mod:Go(2)
    check("opening Travel again reads them again", asked == 40)
end

if failed > 0 then print(failed .. " failed") os.exit(1) end
