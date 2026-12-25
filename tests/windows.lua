-- Run from the root of the repository: lua5.1 tests/windows.lua
-- Stand-ins for the game's windows, with the parts its templates give them. The game's frames are
-- sealed: writing a field on one, or resizing, moving or showing it, fails the test.
local failed = 0
local function Check(name, ok)
    if not ok then failed = failed + 1 end
    print((ok and "ok    " or "FAIL  ") .. name)
end

local combat, sealed, broken = false, false, {}
local LOCKED = { SetSize = true, SetWidth = true, SetHeight = true, SetPoint = true, ClearAllPoints = true, Show = true, Hide = true, SetShown = true, SetParent = true, SetScript = true, SetFrameLevel = true, EnableMouse = true }
local API, real = {}, setmetatable({}, { __mode = "k" })
local function Object(kind, parent)
    local o, d = {}, { kind = kind, parent = parent, alpha = 1, shown = true, level = parent and real[parent].level + 1 or 5, kids = {}, regions = {}, hooks = {}, ours = sealed, keys = {} }
    real[o] = d
    return setmetatable(o, {
        __index = function(_, k)
            if d.keys[k] ~= nil then return d.keys[k] end
            if LOCKED[k] and sealed and not d.ours then return function() broken[#broken + 1] = k end end
            return API[k]
        end,
        __newindex = function(_, k, v)
            if sealed and not d.ours then broken[#broken + 1] = "field " .. tostring(k) end
            d.keys[k] = v
        end,
    })
end
local function Region(kind) return function(self, _, layer)
    local t = Object(kind, self); real[t].layer = layer; table.insert(real[self].regions, t); return t
end end
API.CreateTexture, API.CreateFontString = Region("Texture"), Region("FontString")
API.GetObjectType = function(s) return real[s].kind end
API.IsForbidden = function(s) return real[s].forbidden or false end
API.IsProtected = function(s) return real[s].protected or false end
API.SetAlpha = function(s, a) real[s].alpha = a end
API.GetAlpha = function(s) return real[s].alpha end
API.SetShown = function(s, v) real[s].shown = v and true or false end
API.Show = function(s) real[s].shown = true end
API.Hide = function(s) real[s].shown = false end
API.IsShown = function(s) return real[s].shown end
API.IsEnabled = function(s) return not real[s].disabled end
API.GetChildren = function(s) return unpack(real[s].kids) end
API.GetRegions = function(s) return unpack(real[s].regions) end
API.GetFrameLevel = function(s) return real[s].level end
API.SetFrameLevel = function(s, v) real[s].level = v end
API.GetWidth = function() return 120 end
API.GetHeight = function() return 22 end
API.GetName = function(s) return real[s].name end
API.GetAtlas = function(s) return real[s].atlas end
API.SetTexture = function(s, v) real[s].texture = v end
API.GetTexture = function(s) return real[s].texture end
API.GetText = function(s) return real[s].text end
API.GetDrawLayer = function(s) return real[s].layer end
API.SetBackdrop = function(s, v) real[s].backdrop = v end
API.SetBackdropBorderColor = function(s, r) real[s].color = r end
API.HookScript = function(s, k, fn) local h = real[s].hooks; h[k] = h[k] or {}; table.insert(h[k], fn) end
API.SetScript = function(s, k, fn) real[s].hooks[k] = { fn } end
for _, k in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth", "SetHeight", "SetTexCoord", "SetColorTexture", "SetVertexColor", "SetBlendMode", "SetDesaturated", "SetTextColor", "SetParent", "EnableMouse", "SetDrawLayer" }) do API[k] = function() end end
for k in pairs({ GetNormalTexture = 1, GetPushedTexture = 1, GetDisabledTexture = 1, GetHighlightTexture = 1, GetCheckedTexture = 1, GetDisabledCheckedTexture = 1 }) do
    API[k] = function(s) return real[s][k] end
end
local function Fire(s, script) for _, fn in ipairs(real[s].hooks[script] or {}) do fn(s) end end

function CreateFrame(kind, name, parent)
    local f = Object(kind, parent)
    real[f].name = name
    if parent then table.insert(real[parent].kids, f) end
    if name then _G[name] = f end
    return f
end
function InCombatLockdown() return combat end
function hooksecurefunc(owner, name, fn)
    if type(owner) == "string" then owner, name, fn = _G, owner, name end
    local old = owner[name]
    local new = function(...) old(...) fn(...) end
    if real[owner] then real[owner].keys[name] = new else owner[name] = new end
end
local errors = 0
function securecallfunction(fn, ...) if not pcall(fn, ...) then errors = errors + 1 end end
issecretvalue = function() return false end
local loaded = {}
C_AddOns = { IsAddOnLoaded = function(name) return loaded[name] or false end }

-- The game's templates
local function Keys(f, ...) for _, k in ipairs({ ... }) do f[k] = f:CreateTexture() end return f end
local function Button(parent, name, dialog)
    local b = CreateFrame("Button", name, parent)
    if not dialog then Keys(b, "Left", "Middle", "Right") end
    real[b].GetNormalTexture, real[b].GetPushedTexture = b:CreateTexture(), b:CreateTexture()
    return b
end
local function Edit(parent, name) return Keys(CreateFrame("EditBox", name, parent), "Left", "Middle", "Right") end
local function Inset(parent) local f = Keys(CreateFrame("Frame", nil, parent), "Bg"); f.NineSlice = CreateFrame("Frame", nil, f); return f end
local function Border(parent) local f = Keys(CreateFrame("Frame", nil, parent), "Bg", "TopEdge"); f.layoutType = "Dialog"; f.picture = f:CreateTexture(); return f end
local function Window(name, parent)
    local f = Keys(CreateFrame("Frame", name, parent), "Bg", "TopTileStreaks")
    f.NineSlice = CreateFrame("Frame", nil, f)
    f.PortraitContainer = Keys(CreateFrame("Frame", nil, f), "portrait")
    f.TitleContainer = CreateFrame("Frame", nil, f); f.TitleContainer.TitleText = f.TitleContainer:CreateFontString()
    f.CloseButton, f.Inset = Button(f, nil, true), Inset(f)
    return f
end
local function Tab(parent)
    local t = Keys(CreateFrame("Button", nil, parent), "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive", "LeftHighlight")
    t.LeftActive:Hide()
    return t
end
local function Scroll(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.Track = Keys(CreateFrame("Frame", nil, s), "Begin", "Middle", "End")
    s.Track.Thumb = Keys(CreateFrame("Button", nil, s.Track), "Begin", "Middle", "End")
    s.Back, s.Forward = Keys(CreateFrame("Button", nil, s), "Texture"), Keys(CreateFrame("Button", nil, s), "Texture")
    return s
end

local function Popup(i)
    local p = CreateFrame("Frame", "StaticPopup" .. i)
    p.BG = Keys(CreateFrame("Frame", nil, p), "Top", "Bottom")
    p.CloseButton, p.ExtraButton = Button(p, nil, true), Button(p, nil, true)
    p.ButtonContainer = CreateFrame("Frame", nil, p)
    for n = 1, 4 do p.ButtonContainer["Button" .. n] = Button(p.ButtonContainer, nil, true) end
    p.EditBox = CreateFrame("EditBox", nil, p); p.EditBox.NineSlice = CreateFrame("Frame", nil, p.EditBox)
    p.MoneyInputFrame = CreateFrame("Frame", nil, p); p.gold = Edit(p.MoneyInputFrame, "Gold" .. i)
end
for i = 1, 4 do Popup(i) end
function PanelTemplates_SelectTab(tab) real[tab.LeftActive].shown = true end
function PanelTemplates_DeselectTab(tab) real[tab.LeftActive].shown = false end

local friends = Window("FriendsFrame")
FriendsFrameIcon = friends:CreateTexture()
CreateFrame("Frame", "FriendsFrameBattlenetFrame", friends):CreateTexture()
friends.tab, friends.scroll = Tab(friends), Scroll(friends)
friends.list = CreateFrame("Frame", nil, friends); friends.list.ScrollTarget = CreateFrame("Frame", nil, friends.list)
friends.row = Button(friends.list.ScrollTarget)
friends.drop = Keys(CreateFrame("Button", nil, friends), "Background", "Arrow", "Text")
friends.other = CreateFrame("Frame", nil, friends); friends.other.Border = Border(friends.other)
friends.off = Button(friends); real[friends.off].disabled = true
friends.forbidden = Button(friends); real[friends.forbidden].forbidden = true
local locked = Button(friends); real[locked].protected = true
local trade = Window("TradeFrame")
trade.RecipientOverlay = Keys(CreateFrame("Frame", nil, trade), "portrait", "portraitFrame")
Button(trade, "TradeFrameTradeButton")
TradePlayerItem1NameFrame, TradePlayerItem1SlotTexture = trade:CreateTexture(), trade:CreateTexture()

local split = Keys(CreateFrame("Frame", "StackSplitFrame"), "SingleItemSplitBackground", "MultiItemSplitBackground")
split.OkayButton, split.CancelButton = Button(split), Button(split)
local ready = Window("ReadyCheckListenerFrame")
ready.PortraitContainer.Portrait = ready.PortraitContainer:CreateTexture()
ready.YesButton, ready.NoButton, ready.Inset, ready.CloseButton = Button(ready), Button(ready), nil, nil
CreateFrame("Frame", "LFDRoleCheckPopup"); LFDRoleCheckPopup.Border = Border(LFDRoleCheckPopup)
Button(LFDRoleCheckPopup, "LFDRoleCheckPopupAcceptButton")
Window("AddonList"); AddonList.OkayButton = Keys(CreateFrame("Button", nil, AddonList), "Left", "Center", "Right")
local room = Window("DressUpFrame")
room.CustomSetDetailsPanel = Keys(CreateFrame("Frame", nil, room), "BlackBackground", "frame")
real[room.CustomSetDetailsPanel.frame].atlas = "dressingroom-sideframe"
room.size = CreateFrame("Frame", nil, room)
room.size.MaximizeButton, room.size.MinimizeButton = Button(room.size, nil, true), Button(room.size, nil, true)

local char = Window("CharacterFrame"); char.Bg, char.Inset = nil, nil
char.LeftPaneHost, char.RightPaneHost = CreateFrame("Frame", nil, char), CreateFrame("Frame", nil, char)
char.LeftPaneHost.stone = char.LeftPaneHost:CreateTexture()
char.line = CreateFrame("Frame", nil, char.RightPaneHost); char.line.gold = char.line:CreateTexture()
local rep = CreateFrame("Frame", "ReputationFrame", char)
rep.ScrollBox = CreateFrame("Frame", nil, rep)
rep.ScrollBox.ScrollTarget, rep.ScrollBox.Update = CreateFrame("Frame", nil, rep.ScrollBox), function() end
rep.ScrollBox.GetView = function() return true end
local fold = Keys(CreateFrame("Button"), "art", "glow", "StateIcon")
real[fold.art].atlas, real[fold.glow].atlas = "common-button-list-collapseExpand", "common-button-list-collapseExpand"
local faction = Keys(CreateFrame("Button"), "bar")
rep.ScrollBox.ForEachFrame = function(_, fn) fn(fold) fn(faction) end
local doll = CreateFrame("Frame", "PaperDollFrame", char)
doll.TopBackgroundStripHost = Keys(CreateFrame("Frame", nil, doll), "TopBackgroundStrip")
doll.slot = Keys(CreateFrame("Button", "CharacterHeadSlot", doll), "BorderFrame")
Window("CurrencyTransferLog"); Keys(CurrencyTransferLog, "Background")

local function Alpha(o) return real[o].alpha end
local function Ours(f) local n = 0; for _, k in ipairs(real[f].kids) do if real[k].ours then n = n + 1 end end return n end
local function OurArt(f) local n = 0; for _, r in ipairs(real[f].regions) do if real[r].ours then n = n + 1 end end return n end

-- A menu frame of the game's, which it lends to one menu after another
local function Style(atlas) return { Generate = function(self)
    real[self].regions = {}
    local t = Object("Texture", self); real[t].ours, real[t].atlas = false, atlas
    table.insert(real[self].regions, t); real[self].keys.bg = t
end } end
MenuStyle1Mixin, MenuStyle2Mixin = Style("common-dropdown-bg"), Style("common-dropdown-c-bg")

-- The addon, with the real drawing helpers
local ns, modules = { API = { IsSafeNumber = function(v) return type(v) == "number" end } }, {}
local src = assert(io.open("Core/Canvas.lua")):read("*a")
local function Cut(from, to) local a = assert(src:find(from, 1, true)); return src:sub(a, assert(src:find(to, a, true)) - 1) end
local C = {}
ns.Canvas = C
local art
ns.RegisterSkin = function(_, _, data) art = data end
assert(loadfile("Layouts/Data/iron/OptionsArt.lua"))("GonkastUI", ns)
ns.GetConfig = function() return art end
C.SkinFile = function(f) return f end
C.SkinTga = function(f) return f .. ".tga" end
C.Color = function() return { 1, 1, 1 } end
C.ShadowAlpha = function() return 1 end
C.WINDOW_SHADOW = "shadow"
C.ApplyTexture = function(t, key) t:SetTexture(key) return true end
C.PaintLine = function(t) t:SetTexture("line") end
C.SizePlate = function() end
C.Plate = function(f) f.stone = f:CreateTexture() end
assert(loadstring("local C, ns = ...\n" .. Cut("local LONG_CAP", "C.PaintLine = ")))(C, ns)
ns.NewModule = function(_, name) modules[name] = {}; return modules[name] end
assert(loadfile("Components/Windows/Kit.lua"))("GonkastUI", ns)
assert(loadfile("Components/Windows/Windows.lua"))("GonkastUI", ns)
local M = modules.Windows
local events = {}
M.RegisterEvent = function(_, e, fn) events[e] = fn end
M.UnregisterEvent = function(_, e) events[e] = nil end

-- Everything off
M.db = { profile = {} }
for _, g in ipairs(M.GROUPS) do M.db.profile[g[1]] = false end
sealed = true
M:OnEnable()
Check("nothing changes with every group off", Alpha(StaticPopup1.BG.Top) == 1 and Alpha(friends.NineSlice) == 1 and Alpha(trade.NineSlice) == 1 and not events.ADDON_LOADED)

-- One group at a time
M.db.profile.popups = true
M:OnEnable()
Check("each group is on its own", Alpha(StaticPopup1.BG.Top) == 0 and Alpha(friends.NineSlice) == 1)
Check("the popup's art is ours", Ours(StaticPopup1.BG) == 2 and Alpha(StaticPopup4.BG.Bottom) == 0)
Check("nothing is added to the popup, which measures its children", Ours(StaticPopup1) == 0 and Ours(StaticPopup1.ButtonContainer) == 0)
Check("popup buttons, text box and money box", OurArt(StaticPopup1.ButtonContainer.Button1) > 0 and Alpha(StaticPopup1.EditBox.NineSlice) == 0 and Alpha(StaticPopup1.gold.Left) == 0)
local before = OurArt(StaticPopup1.ButtonContainer.Button1)

for _, g in ipairs(M.GROUPS) do M.db.profile[g[1]] = true end
combat = true
M:OnEnable()
Check("dressed only once", OurArt(StaticPopup1.ButtonContainer.Button1) == before and Ours(StaticPopup1.BG) == 2)
Check("windows: frame, background and inset", Alpha(friends.NineSlice) == 0 and Alpha(friends.Bg) == 0 and Alpha(friends.Inset.Bg) == 0 and Ours(friends.Inset) == 1)
Check("inside: scroll bar, drop-down, dialog", Alpha(friends.scroll.Track.Thumb.Middle) == 0 and Alpha(friends.drop.Arrow) == 0 and Alpha(friends.other.Border.TopEdge) == 0)
Check("a dialog keeps its picture", Alpha(friends.other.Border.picture) == 1)
Check("rows of a list are left alone", Alpha(friends.row.Left) == 1)
Check("forbidden frames are left alone", Alpha(friends.forbidden.Left) == 1)
Check("protected frames wait in combat", Alpha(locked.Left) == 1)
combat = false
Fire(friends, "OnShow")
Check("and are dressed the next time the window opens", Alpha(locked.Left) == 0)

local late = nil
sealed = false; late = Button(friends); sealed = true
Fire(friends, "OnShow")
Check("what the game adds later is dressed too", Alpha(late.Left) == 0)

local plates = {}
for _, k in ipairs(real[friends.tab].kids) do if real[k].ours then plates[#plates + 1] = k end end
local function On() return real[real[plates[1]].regions[1]].shown, real[real[plates[2]].regions[1]].shown end
local a, b = On()
PanelTemplates_SelectTab(friends.tab)
local c, d = On()
PanelTemplates_DeselectTab(friends.tab)
local e, f = On()
Check("tabs follow the game's", not a and b and c and not d and not e and f)

local function Lit(btn) for _, r in ipairs(real[btn].regions) do if real[r].ours then return real[r].alpha end end end
Check("a disabled button looks disabled", Lit(friends.off) < 1)
real[friends.off].disabled = nil
Fire(friends.off, "OnEnable")
Check("and comes back", Lit(friends.off) == 1)

Check("trade keeps its slots and loses the parchment", Alpha(TradePlayerItem1NameFrame) == 0 and Alpha(TradePlayerItem1SlotTexture) == 1 and Alpha(trade.RecipientOverlay.portraitFrame) == 0)
Check("nothing is added to the other player's portrait, which measures its children", Ours(trade.RecipientOverlay) == 0 and OurArt(trade.RecipientOverlay) == 0)

-- Menus
sealed = false; local menu = CreateFrame("Frame"); sealed = true
MenuStyle1Mixin.Generate(menu)
local mine = real[menu].kids[1]
Check("menus: ours in place of the game's", mine and Alpha(menu.bg) == 0 and real[mine].shown and real[mine].level == real[menu].level)
Fire(mine, "OnHide")
Check("hides when the menu closes", not real[mine].shown)
MenuStyle2Mixin.Generate(menu)
Check("the same frame lent again gets no second one", #real[menu].kids == 1 and real[mine].shown)

-- Trainers load late
Check("waits for the trainer window", events.ADDON_LOADED ~= nil)
events.ADDON_LOADED(nil, "Blizzard_Something")
sealed = false
local trainer = Window("ClassTrainerFrame")
trainer.BG, trainer.TrainButton = trainer:CreateTexture(), Button(trainer)
trainer.ScrollBox = CreateFrame("Frame", nil, trainer)
local row = CreateFrame("Button"); row.icon = row:CreateTexture(); real[row].GetNormalTexture = row:CreateTexture()
local rows = {}
trainer.ScrollBox.ScrollTarget, trainer.ScrollBox.Update = CreateFrame("Frame"), function() end
trainer.ScrollBox.GetView = function() return true end
trainer.ScrollBox.ForEachFrame = function(_, fn) for _, r in ipairs(rows) do fn(r) end end
sealed = true
events.ADDON_LOADED(nil, "Blizzard_TrainerUI")
Check("dresses it when it loads, and waits for the others", Alpha(trainer.NineSlice) == 0 and Alpha(trainer.BG) == 0 and events.ADDON_LOADED ~= nil)
rows[1] = row
trainer.ScrollBox:Update()
trainer.ScrollBox:Update()
Check("its rows, once each", Alpha(real[row].GetNormalTexture) == 0 and Ours(row) == 1)

local function Mine(f, i) local n = 0; for _, k in ipairs(real[f].kids) do if real[k].ours then n = n + 1; if n == (i or 1) then return real[k] end end end end
-- The character window, whose first tab belongs to the addon's own panel
Check("character: both halves, at the level of the window", Alpha(char.LeftPaneHost.stone) == 0 and Alpha(char.line.gold) == 0 and Mine(char.LeftPaneHost).level == real[char].level and Mine(char.RightPaneHost).level == real[char].level)
Check("character: folding titles, not the rows", Alpha(fold.art) == 0 and Alpha(fold.glow) == 0 and Alpha(fold.StateIcon) == 1 and OurArt(fold) > 0 and OurArt(faction) == 0)
Check("character: gear slots are not touched", Alpha(doll.slot.BorderFrame) == 1 and Ours(doll.slot) == 0 and OurArt(doll.slot) == 0 and Alpha(doll.TopBackgroundStripHost.TopBackgroundStrip) == 0)
local folded = OurArt(fold)
sealed = true; Fire(char, "OnShow"); rep.ScrollBox:Update(); sealed = false
Check("character: only once", OurArt(fold) == folded and Ours(char.LeftPaneHost) == 1)
Check("currency log", Alpha(CurrencyTransferLog.Background) == 0 and Alpha(CurrencyTransferLog.NineSlice) == 0)

-- Second group of windows. The list of a side panel, a border laid over the contents, side tabs...
local function Load(addon) sealed = true; events.ADDON_LOADED(nil, addon); sealed = false end
sealed = false
Check("split a stack: art, box and buttons", Alpha(split.SingleItemSplitBackground) == 0 and Alpha(split.MultiItemSplitBackground) == 0 and Ours(split) == 3 and OurArt(split.OkayButton) > 0)
Check("ready check: window, medallion and buttons", Alpha(ready.NineSlice) == 0 and Ours(ready) == 3 and OurArt(ready.YesButton) > 0)
Check("role check: dialog and its accept button", Alpha(LFDRoleCheckPopup.Border.TopEdge) == 0 and OurArt(LFDRoleCheckPopupAcceptButton) > 0)
Check("addon list: buttons of three pieces", Alpha(AddonList.OkayButton.Center) == 0 and OurArt(AddonList.OkayButton) > 0)
Check("dressing room: side panel keeps its backdrop, resize buttons", Alpha(room.CustomSetDetailsPanel.frame) == 0 and Alpha(room.CustomSetDetailsPanel.BlackBackground) == 1 and Ours(room.CustomSetDetailsPanel) == 2 and OurArt(room.size.MaximizeButton) > 0)

local guild = Window("CommunitiesFrame")
guild.PortraitOverlay = Keys(CreateFrame("Frame", nil, guild), "Portrait", "TabardEmblem")
guild.CommunitiesList = Keys(CreateFrame("Frame", nil, guild), "Bg", "TopFiligree")
guild.CommunitiesList.FilligreeOverlay = Keys(CreateFrame("Frame", nil, guild.CommunitiesList), "TopBar")
guild.CommunitiesList.InsetFrame = Inset(guild.CommunitiesList); guild.CommunitiesList.InsetFrame.Bg:Hide()
local club = Keys(CreateFrame("Button"), "Background", "Selection", "Icon")
local clubs = CreateFrame("Frame", nil, guild.CommunitiesList)
guild.CommunitiesList.ScrollBox, clubs.ScrollTarget, clubs.Update = clubs, CreateFrame("Frame"), function() end
clubs.GetView, clubs.ForEachFrame = function() return true end, function(_, fn) fn(club) end
guild.MemberList = CreateFrame("Frame", nil, guild)
guild.MemberList.InsetFrame = Inset(guild.MemberList); guild.MemberList.InsetFrame.Bg:Hide()
guild.MemberList.ColumnDisplay = Keys(CreateFrame("Frame", nil, guild.MemberList), "Background", "TopTileStreaks", "InsetBorderTopLeft", "InsetBorderLeft")
guild.ChatTab = Keys(CreateFrame("CheckButton", nil, guild), "Icon", "IconOverlay")
guild.ChatTab.back = guild.ChatTab:CreateTexture(nil, "BORDER")
guild.log = CreateFrame("Frame", "CommunitiesGuildLogFrame"); Keys(guild.log, "Bg", "TopBorder")
guild.log.x = Button(guild.log, nil, true); real[real[guild.log.x].GetNormalTexture].atlas = "RedButton-Exit"
guild.log.close = Button(guild.log, "CommunitiesGuildLogFrameCloseButton")
guild.log.note = CreateFrame("Frame", nil, guild.log); guild.log.note.layoutType, guild.log.note.NineSlice = "TooltipDefaultLayout", CreateFrame("Frame", nil, guild.log.note)
guild.text = Keys(CreateFrame("ScrollFrame", nil, guild), "TopLeftTex", "MiddleTex")
Load("Blizzard_Communities")
Check("a frame laid over a list only gets a border", Mine(guild.MemberList.InsetFrame).backdrop.edgeFile and not Mine(guild.MemberList.InsetFrame).backdrop.bgFile and Alpha(guild.MemberList.InsetFrame.NineSlice) == 0)
Check("one border around the guild list", Ours(guild.CommunitiesList) == 1 and Ours(guild.CommunitiesList.InsetFrame) == 0 and Alpha(guild.CommunitiesList.InsetFrame.NineSlice) == 0 and Alpha(guild.CommunitiesList.FilligreeOverlay.TopBar) == 0)
Check("guild rows keep icon and selection", Alpha(club.Background) == 0 and Alpha(club.Selection) == 1 and Alpha(club.Icon) == 1 and Ours(club) == 1)
Check("the medallion goes away with the portrait", Ours(guild.PortraitOverlay) == 1 and Alpha(guild.PortraitOverlay.TabardEmblem) == 1)
Check("column titles and loose lines", Alpha(guild.MemberList.ColumnDisplay.Background) == 0 and Alpha(guild.MemberList.ColumnDisplay.InsetBorderLeft) == 0)
Check("side tabs keep their icon", Alpha(guild.ChatTab.back) == 0 and Alpha(guild.ChatTab.Icon) == 1)
Check("a close button is told from one with text", OurArt(guild.log.x) == 3 and Alpha(guild.log.close.Left) == 0 and Alpha(guild.log.TopBorder) == 0)
Check("notes and long texts", Alpha(guild.log.note.NineSlice) == 0 and Ours(guild.log.note) == 1 and Alpha(guild.text.MiddleTex) == 0 and Ours(guild.text) == 1)

local inspect = Window("InspectFrame")
InspectModelFrameBorderTop = inspect:CreateTexture()
local side = Keys(CreateFrame("Frame", nil, inspect), "Background", "SelectedTexture", "Icon")
side.SetFillToInterior, side.SetChecked = function() end, function(s, on) real[s.SelectedTexture].shown = on end
side:SetChecked(false)
Load("Blizzard_InspectUI")
local box = Mine(side)
local was = box.color
side:SetChecked(true)
Check("inspect: side tabs light the chosen one", Alpha(InspectModelFrameBorderTop) == 0 and Alpha(side.Background) == 0 and was < 1 and box.color == 1)

local macros = Window("MacroFrame")
MacroFramePortrait, MacroHorizontalBarLeft, macros.bar, macros.slot = macros:CreateTexture(), macros:CreateTexture(), macros:CreateTexture(), macros:CreateTexture()
MacroHorizontalBarLeft:SetTexture(7); macros.bar:SetTexture(7); macros.slot:SetTexture(8)
CREATE_MACROS = "Create"
local icons = Keys(CreateFrame("Frame", "MacroPopupFrame", macros), "BG")
icons.BorderBox = Keys(CreateFrame("Frame", nil, icons), "TopEdge"); real[icons.BorderBox].level = 50
icons.BorderBox.OkayButton = Button(icons.BorderBox)
Load("Blizzard_MacroUI")
Check("macros: the line across, not the slot", Alpha(MacroHorizontalBarLeft) == 0 and Alpha(macros.bar) == 0 and Alpha(macros.slot) == 1)
Check("choosing an icon: ours stays under the icons", Ours(icons.BorderBox) == 0 and Ours(icons) == 2 and Mine(icons, 2).level < 50 and Alpha(icons.BorderBox.TopEdge) == 0)

local journal = Window("CollectionsJournal")
journal.wood = Inset(journal); Keys(journal.wood, "BackgroundTile")
journal.count = Keys(CreateFrame("Frame", nil, journal), "Bg", "BorderTopLeft", "BorderBottomRight")
real[journal].protected, combat = true, true
Load("Blizzard_Collections")
Check("collections wait out the fight", Alpha(journal.NineSlice) == 1 and Ours(journal) == 0)
combat = false; sealed = true; Fire(journal, "OnShow"); sealed = false
Check("collections: dark names keep the wood behind them", Alpha(journal.NineSlice) == 0 and Alpha(journal.wood.BackgroundTile) == 1 and not Mine(journal.wood).backdrop.bgFile and Alpha(journal.count.Bg) == 0)

local auction = Window("AuctionHouseFrame")
auction.ItemList = Keys(CreateFrame("Frame", nil, auction), "Background"); auction.ItemList.NineSlice = CreateFrame("Frame", nil, auction.ItemList)
auction.ItemList.RefreshFrame = CreateFrame("Frame", nil, auction.ItemList)
auction.ItemList.RefreshFrame.RefreshButton = Button(auction.ItemList.RefreshFrame, nil, true)
Keys(auction.ItemList.RefreshFrame.RefreshButton, "Icon")
Load("Blizzard_AuctionHouseUI")
local refresh = auction.ItemList.RefreshFrame.RefreshButton
Check("auction house: lists and icon buttons", Alpha(auction.ItemList.Background) == 0 and Ours(auction.ItemList) == 1 and Alpha(real[refresh].GetNormalTexture) == 0 and Alpha(refresh.Icon) == 1 and Ours(refresh) == 1)

-- Spellbook, talents and professions
local spells = Window("PlayerSpellsFrame")
local book = Keys(CreateFrame("Frame", nil, spells), "TopBar", "BookBGLeft", "BookBGRight", "Bookmark")
spells.SpellBookFrame = book
local function Colored(parent) local fs = parent:CreateFontString(); fs.SetTextColor = function(s, r) real[s].color, real[s].times = r, (real[s].times or 0) + 1 end return fs end
book.PagedSpellsFrame = CreateFrame("Frame", nil, book)
local pages = book.PagedSpellsFrame
pages.PagingControls = CreateFrame("Frame", nil, pages); pages.PagingControls.PageText = Colored(pages.PagingControls)
local chapter = Keys(CreateFrame("Frame"), "Backplate", "Border"); chapter.Text = Colored(chapter)
local spell = Keys(CreateFrame("Frame"), "Backplate"); spell.TextContainer = CreateFrame("Frame", nil, spell); spell.TextContainer.Name = Colored(spell.TextContainer)
local another = CreateFrame("Frame"); another.TextContainer = CreateFrame("Frame", nil, another); another.TextContainer.Name = Colored(another.TextContainer)
local shown = { chapter, spell }
pages.ForEachFrame = function(_, fn) for _, r in ipairs(shown) do if fn(r) then return end end end
pages.DisplayViewsForCurrentPage = function() end
local school = Keys(CreateFrame("Button", nil, book), "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive", "SquareBackground", "SquareBackgroundActive", "SquareBackgroundActiveGlow", "Icon")
school.squareMode = true
school.SetTabSelected = function(s, on) real[s.SquareBackgroundActive].shown = on end
school:SetTabSelected(false)
local talents = Keys(CreateFrame("Frame", nil, spells), "Background", "ClassBackground", "BackgroundBorder")
spells.TalentsFrame, talents.ApplyButton = talents, Button(talents)
local save = CreateFrame("Frame", "ClassTalentLoadoutCreateDialog")
save.Border, save.AcceptButton, save.CancelButton = Border(save), Button(save), Button(save)
real[spells].protected, combat = true, true
real[book].protected, real[talents].protected = true, true
Load("Blizzard_PlayerSpells")
Check("spellbook in combat: the parchment and its dark text go together", Alpha(book.BookBGLeft) == 1 and not real[spell.TextContainer.Name].color and Alpha(talents.BackgroundBorder) == 1)
combat = false; sealed = true; Fire(spells, "OnShow"); sealed = false
Check("spellbook: our box for the parchment", Alpha(spells.NineSlice) == 0 and Alpha(book.TopBar) == 0 and Alpha(book.BookBGLeft) == 0 and Alpha(book.Bookmark) == 0 and Mine(book).backdrop.bgFile)
Check("spellbook: light text, on every row", real[spell.TextContainer.Name].color > 0.8 and real[chapter.Text].color and real[pages.PagingControls.PageText].color > 0.8)
Check("spellbook: the plate of a chapter goes, the one that lights a spell stays", Alpha(chapter.Backplate) == 0 and Alpha(chapter.Border) == 1 and Alpha(spell.Backplate) == 1)
shown[3] = another
sealed = true; pages:DisplayViewsForCurrentPage(); sealed = false
Check("spellbook: rows of the next page, once each", real[another.TextContainer.Name].color > 0.8 and real[spell.TextContainer.Name].times == 1)
local mark = Mine(school)
local dark = mark.color
sealed = true; school:SetTabSelected(true); sealed = false
Check("spellbook: icon tabs light the chosen one", Ours(school) == 1 and Alpha(school.SquareBackground) == 0 and Alpha(school.SquareBackgroundActiveGlow) == 0 and Alpha(school.Icon) == 1 and dark < 1 and mark.color == 1)
Check("talents keep the class behind them", Alpha(talents.ClassBackground) == 1 and Alpha(talents.Background) == 1 and Alpha(talents.BackgroundBorder) == 0
    and not Mine(talents).backdrop.bgFile and Mine(talents).level > real[talents].level and OurArt(talents.ApplyButton) > 0)
Check("saving a build", Alpha(save.Border.TopEdge) == 0 and OurArt(save.AcceptButton) > 0 and OurArt(save.CancelButton) > 0)

local craft = Window("ProfessionsFrame")
local bench = CreateFrame("Frame", nil, craft); craft.CraftingPage = bench
bench.back = bench:CreateTexture(); real[bench.back].atlas = "Profession-Background-Template2"
local function Recipes(parent)
    local list = Keys(CreateFrame("Frame", nil, parent), "Background"); list.BackgroundNineSlice = CreateFrame("Frame", nil, list)
    local scroll = CreateFrame("Frame", nil, list); list.ScrollBox = scroll
    scroll.ScrollTarget, scroll.Update, scroll.GetView = CreateFrame("Frame"), function() end, function() return true end
    local kind, recipe = Keys(CreateFrame("Button"), "art"), Keys(CreateFrame("Button"), "art")
    kind.CollapseButton = CreateFrame("Button", nil, kind)
    real[kind.art].atlas, real[recipe.art].atlas = "common-button-list-collapseExpand", "other"
    scroll.ForEachFrame = function(_, fn) fn(kind) fn(recipe) end
    list.kind, list.recipe = kind, recipe
    return list
end
bench.RecipeList = Recipes(bench)
local function Schematic(parent) local f = Keys(CreateFrame("Frame", nil, parent), "Background", "edge"); real[f.edge].atlas = "common-insideframe"; f.NineSlice = CreateFrame("Frame", nil, f); return f end
bench.SchematicForm = Schematic(bench)
local quality = Window(nil, bench.SchematicForm); bench.SchematicForm.QualityDialog = quality
quality.back = quality:CreateTexture(); real[quality.back].atlas = "Professions-QualityWindow-Background"
quality.AcceptButton = Button(quality)
bench.RankBar = Keys(CreateFrame("Frame", nil, bench), "Border", "Background", "Fill")
bench.CreateButton = Keys(CreateFrame("Button", nil, bench), "Left", "Center", "Right")
craft.OrdersPage = CreateFrame("Frame", nil, craft); craft.OrdersPage.BrowseFrame = CreateFrame("Frame", nil, craft.OrdersPage)
craft.OrdersPage.BrowseFrame.RecipeList = Recipes(craft.OrdersPage.BrowseFrame)
craft.OrdersPage.OrderView = CreateFrame("Frame", nil, craft.OrdersPage); craft.OrdersPage.OrderView.OrderDetails = Schematic(craft.OrdersPage.OrderView)
Load("Blizzard_Professions")
Check("professions: window and list of recipes", Alpha(craft.NineSlice) == 0 and Alpha(bench.back) == 0 and Alpha(bench.RecipeList.Background) == 0 and Alpha(bench.RecipeList.BackgroundNineSlice) == 0 and Ours(bench.RecipeList) == 1)
Check("professions: folding titles, not the recipes", Alpha(bench.RecipeList.kind.art) == 0 and Ours(bench.RecipeList.kind) == 1 and OurArt(bench.RecipeList.kind) == 1 and Ours(bench.RecipeList.recipe) == 0 and Alpha(bench.RecipeList.recipe.art) == 1 and OurArt(bench.RecipeList.recipe) == 0)
Check("professions: a recipe keeps the picture of its trade", Alpha(bench.SchematicForm.Background) == 1 and Alpha(bench.SchematicForm.edge) == 0 and Alpha(bench.SchematicForm.NineSlice) == 0 and not Mine(bench.SchematicForm).backdrop.bgFile)
Check("professions: the bar keeps its fill", Alpha(bench.RankBar.Border) == 0 and Alpha(bench.RankBar.Fill) == 1 and Alpha(bench.RankBar.Background) == 1 and Mine(bench.RankBar).backdrop.edgeSize == 10)
Check("professions: create button and quality window", OurArt(bench.CreateButton) > 0 and Alpha(quality.back) == 0 and Alpha(quality.NineSlice) == 0 and OurArt(quality.AcceptButton) > 0)
Check("professions: orders to craft", Ours(craft.OrdersPage.BrowseFrame.RecipeList) == 1 and Alpha(craft.OrdersPage.OrderView.OrderDetails.Background) == 1 and Alpha(craft.OrdersPage.OrderView.OrderDetails.NineSlice) == 0)

local tome = Window("ProfessionsBookFrame"); ProfessionsBookPage1 = tome:CreateTexture()
Load("Blizzard_ProfessionsBook")
Check("professions book: its pages stay in sight", Alpha(tome.NineSlice) == 0 and Alpha(ProfessionsBookPage1) == 1 and Alpha(tome.Inset.NineSlice) == 0 and Ours(tome.Inset) == 0)

local customer = Window("ProfessionsCustomerOrdersFrame")
customer.MoneyFrameBorder = CreateFrame("Frame", nil, customer); customer.gold = customer.MoneyFrameBorder:CreateTexture()
customer.Form = CreateFrame("Frame", nil, customer)
local listings = Window(nil, customer.Form); customer.Form.CurrentListings = listings
listings.CloseButton = Button(listings)
customer.MyOrdersPage = CreateFrame("Frame", nil, customer)
customer.MyOrdersPage.RefreshButton = Keys(Button(customer.MyOrdersPage, nil, true), "Icon")
Load("Blizzard_ProfessionsCustomerOrders")
Check("crafting orders: window, money and refresh", Alpha(customer.NineSlice) == 0 and Alpha(customer.gold) == 0 and Ours(customer.MyOrdersPage.RefreshButton) == 1)
Check("crafting orders: a close button with text is not a cross", Alpha(listings.CloseButton.Left) == 0 and Alpha(listings.NineSlice) == 0)

-- Group finder: Forever's, then Retail's
local function List(parent, ...)
    local scroll, all = CreateFrame("Frame", nil, parent), { ... }
    parent.ScrollBox, scroll.ScrollTarget, scroll.Update = scroll, CreateFrame("Frame"), function() end
    scroll.GetView, scroll.ForEachFrame = function() return true end, function(_, fn) for _, r in ipairs(all) do fn(r) end end
    return scroll
end
local hub = CreateFrame("Frame", "LFGParentFrame")
CreateFrame("Button", "LFGParentFramePortrait", hub)
local offer, browse, who = Window("LFGListingFrame", hub), Window("LFGBrowseFrame", hub), Window("LFGWhoListFrame", hub)
offer.CloseButton, browse.CloseButton, who.CloseButton = nil, nil, nil
offer.RolesSection = Keys(CreateFrame("Frame", nil, offer), "stone")
offer.Inset, browse.Inset, who.Inset = Keys(CreateFrame("Frame", nil, offer), "CustomBG", "Border"), Keys(CreateFrame("Frame", nil, browse), "CustomBG", "Border"), nil
offer.PostButton, offer.SoloRoleButtons = Button(offer), CreateFrame("Frame", nil, offer)
offer.SoloRoleButtons.Tank = CreateFrame("Button", nil, offer.SoloRoleButtons)
local tick = CreateFrame("CheckButton", nil, offer.SoloRoleButtons.Tank); offer.SoloRoleButtons.Tank.CheckButton = tick
real[tick].GetCheckedTexture = tick:CreateTexture()
Keys(who, "BackgroundArt", "headerBackground", "insideFrame")
local heading = Keys(CreateFrame("Button"), "ResultBG", "CollapseIcon", "Highlight")
local group = Keys(CreateFrame("Button"), "ResultBG", "Selected")
local person = Keys(CreateFrame("Button"), "Background", "Selected"); person.InviteButton = Button(person, nil, true)
List(browse, heading, group); List(who, person)
Load("Blizzard_GroupFinder_VanillaStyle")
Check("group finder: the three windows", Alpha(offer.NineSlice) == 0 and Alpha(browse.NineSlice) == 0 and Alpha(who.NineSlice) == 0 and Ours(hub) == 1)
Check("group finder: a box for the insides", Alpha(offer.Inset.CustomBG) == 0 and Alpha(browse.Inset.CustomBG) == 0 and Alpha(browse.Inset.Border) == 0 and Ours(offer.Inset) == 1 and Ours(browse.Inset) == 1 and Alpha(who.BackgroundArt) == 0 and Alpha(who.insideFrame) == 0 and Alpha(offer.RolesSection.stone) == 0)
Check("group finder: roles and posting", tostring(real[real[tick].GetCheckedTexture].texture):find("checkbox_checked") and OurArt(offer.PostButton) > 0)
Check("group finder: titles and people, not the groups", Alpha(heading.ResultBG) == 0 and Alpha(heading.Highlight) == 0 and Ours(heading) == 1 and OurArt(heading) == 1 and Alpha(group.ResultBG) == 1 and Ours(group) == 0
    and Alpha(person.Background) == 0 and Alpha(person.Selected) == 1 and Ours(person) == 1 and Ours(person.InviteButton) == 1)

-- Achievements, and the Legacy window Forever has instead
local feats = Keys(CreateFrame("Frame", "AchievementFrame"), "TopEdge", "Background")
AchievementFrameWoodBorderTopLeft, AchievementFrameMetalBorderTop = feats:CreateTexture(), feats:CreateTexture()
feats.Header = Keys(CreateFrame("Frame", nil, feats), "Left", "PointBorder", "Shield")
feats.Categories = CreateFrame("Frame", nil, feats)
local kind = CreateFrame("Frame"); kind.Button = Keys(CreateFrame("Button", nil, kind), "Background", "Light")
List(feats.Categories, kind)
local cards = CreateFrame("Frame", "AchievementFrameAchievements", feats); Keys(cards, "Background")
local card = Keys(CreateFrame("Button"), "Background"); List(cards, card)
Load("Blizzard_AchievementUI")
Check("achievements: frame, header and categories", Alpha(feats.TopEdge) == 0 and Alpha(AchievementFrameWoodBorderTopLeft) == 0 and Alpha(AchievementFrameMetalBorderTop) == 0 and Alpha(feats.Header.Left) == 0
    and Alpha(feats.Header.Shield) == 1 and Ours(feats.Header) == 2 and Alpha(kind.Button.Background) == 0 and Alpha(kind.Button.Light) == 1 and Ours(kind.Button) == 1)
Check("achievements: the cards keep the parchment under their black text", Alpha(card.Background) == 1 and Ours(card) == 0)

local legacy = Window("LegacySystemFrame")
legacy.ChallengesPage, legacy.TreePage = Keys(CreateFrame("Frame", nil, legacy), "Background"), Keys(CreateFrame("Frame", nil, legacy), "Background")
local tasks = CreateFrame("Frame", nil, legacy.ChallengesPage); legacy.ChallengesPage.CategoryList = tasks
local chosen = CreateFrame("Button"); real[chosen].GetNormalTexture = chosen:CreateTexture()
chosen.SetSelected = function(s, on) real[s].keys.selected = on end
List(tasks, chosen)
Load("Blizzard_LegacySystem")
Check("legacy: the challenges on our boxes, the tree on its picture", Alpha(legacy.ChallengesPage.Background) == 0 and Ours(tasks) == 1 and Alpha(legacy.TreePage.Background) == 1
    and not Mine(legacy.TreePage).backdrop.bgFile and Mine(legacy.TreePage).level > real[legacy.TreePage].level)
local dull = Mine(chosen).color
sealed = true; chosen:SetSelected(true); sealed = false
Check("legacy: the chosen category is lit", Alpha(real[chosen].GetNormalTexture) == 0 and dull < 1 and Mine(chosen).color == 1)
sealed = true; chosen:SetSelected(false); sealed = false
Check("legacy: and goes dark when the row is lent to another", Mine(chosen).color == dull)

local months = CreateFrame("Frame", "CalendarFrame")
CalendarFrameTopLeftTexture, CalendarWeekday7Background, CalendarWeekdaySelectedTexture = months:CreateTexture(), months:CreateTexture(), months:CreateTexture()
local day = Keys(CreateFrame("Button", "CalendarDayButton42", months), "Event"); real[day].GetNormalTexture = day:CreateTexture()
local create = CreateFrame("Frame", "CalendarCreateEventFrame", months)
create.Border, create.Header = Border(create), Keys(CreateFrame("Frame", nil, create), "LeftBG", "RightBG", "CenterBG")
Button(create, "CalendarCreateEventCreateButton"); CalendarCreateEventCreateButtonBorder = CalendarCreateEventCreateButton:CreateTexture()
Load("Blizzard_Calendar")
Check("calendar: frame and days, not what they show", Alpha(CalendarFrameTopLeftTexture) == 0 and Alpha(CalendarWeekday7Background) == 0 and Alpha(CalendarWeekdaySelectedTexture) == 1
    and Alpha(real[day].GetNormalTexture) == 0 and Alpha(day.Event) == 1 and Ours(day) == 1)
Check("calendar: creating an event", Alpha(create.Border.TopEdge) == 0 and Alpha(create.Header.CenterBG) == 0 and Ours(create.Header) == 1 and Alpha(CalendarCreateEventCreateButtonBorder) == 0 and OurArt(CalendarCreateEventCreateButton) > 0)

local pve = Window("PVEFrame")
PVEFrameBlueBg, pve.shadows = pve:CreateTexture(), Keys(CreateFrame("Frame", nil, pve), "left")
LFGListFrame = CreateFrame("Frame", nil, pve); LFGListFrame.SearchPanel = CreateFrame("Frame", nil, LFGListFrame)
LFGListFrame.SearchPanel.RefreshButton, LFGListFrame.SearchPanel.SignUpButton = Button(LFGListFrame.SearchPanel, nil, true), Button(LFGListFrame.SearchPanel)
local ask = CreateFrame("Frame", "LFGListInviteDialog"); ask.Border, ask.AcceptButton = Border(ask), Button(ask)
sealed = true
for _, g in ipairs(M.GROUPS) do if g[1] == "finder" then g[4]() end end
sealed = false
Check("group finder of Retail", Alpha(pve.NineSlice) == 0 and Alpha(PVEFrameBlueBg) == 0 and Alpha(pve.shadows.left) == 0 and Ours(LFGListFrame.SearchPanel.RefreshButton) == 1
    and OurArt(LFGListFrame.SearchPanel.SignUpButton) > 0 and Alpha(ask.Border.TopEdge) == 0 and OurArt(ask.AcceptButton) > 0)

-- The game's options
local panel = Keys(CreateFrame("Frame", "SettingsPanel"), "inner")
real[panel.inner].atlas = "Options_InnerFrame"
panel.Bg, panel.NineSlice = CreateFrame("Frame", nil, panel), Keys(CreateFrame("Frame", nil, panel), "TopEdge")
panel.NineSlice.Text = panel.NineSlice:CreateFontString()
panel.ClosePanelButton, panel.ApplyButton, panel.CloseButton, panel.SearchBox = Button(panel, nil, true), Button(panel), Button(panel), Edit(panel)
local function Minimal(parent)
    local t = Keys(CreateFrame("Button", nil, parent), "Left", "Middle", "Right")
    t.selectedLeftTexture, t.selected = "Options_Tab_Active_Left", false
    t.OnSelected = function() end
    return t
end
panel.GameTab, panel.AddOnsTab = Minimal(panel), Minimal(panel)
panel.GameTab.selected = true
panel.CategoryList, panel.Container = CreateFrame("Frame", nil, panel), CreateFrame("Frame", nil, panel)
local kindTitle, first, second = Keys(CreateFrame("Frame"), "Background"), Keys(CreateFrame("Button"), "Texture"), Keys(CreateFrame("Button"), "Texture")
for i, row in ipairs({ first, second }) do
    row.Toggle, row.UpdateStateInternal = CreateFrame("Button", nil, row), function() end
    real[row.Texture].shown, real[row.Texture].atlas = i == 1, "Options_List_Active"
end
List(panel.CategoryList, kindTitle, first, second)
panel.Container.SettingsCanvas = CreateFrame("Frame", nil, panel.Container)
local foreign = Button(panel.Container.SettingsCanvas)
local values = CreateFrame("Frame", nil, panel.Container); panel.Container.SettingsList = values
values.Header = CreateFrame("Frame", nil, values); values.Header.DefaultsButton = Button(values.Header)
local line = CreateFrame("Frame")
line.box = Keys(CreateFrame("CheckButton", nil, line), "HoverBackground"); real[line.box].GetCheckedTexture = line.box:CreateTexture()
line.sliding = CreateFrame("Frame", nil, line); line.sliding.Slider = Keys(CreateFrame("Slider", nil, line.sliding), "Left", "Middle", "Right", "Thumb")
line.next = Keys(CreateFrame("Button", nil, line), "Background", "Icon"); line.next.normalAtlas = "common-dropdown-icon-next"
local keys = CreateFrame("Frame"); keys.Button = Keys(CreateFrame("Button", nil, keys), "Left", "Right", "nameless")
real[keys.Button.Right].atlas = "Options_ListExpand_Right"
keys.EvaluateVisibility, keys.bindingsPool = function() end, {}
local function KeyButton() local b = Keys(CreateFrame("Button", nil, keys), "TopLeft", "MiddleMiddle"); real[b].GetHighlightTexture = b:CreateTexture() return b end
keys.one = KeyButton()
keys.Init = function() sealed = false; keys.two = KeyButton(); sealed = true end
local quality = CreateFrame("Frame"); quality.NineSlice = Keys(CreateFrame("Frame", nil, quality), "TopEdge")
quality.BaseTab, quality.RaidTab = Minimal(quality), Minimal(quality)
List(values, line, keys, quality)
local quick = CreateFrame("Button", "QuickKeybindFrame"); quick.BG, quick.OkayButton = Border(quick), Button(quick)
sealed = true
for _, g in ipairs(M.GROUPS) do if g[1] == "options" then g[4]() end end
sealed = false
Check("options: the frame goes, its title stays", Alpha(panel.Bg) == 0 and Alpha(panel.inner) == 0 and Alpha(panel.NineSlice) == 1 and Alpha(panel.NineSlice.TopEdge) == 0 and Alpha(panel.NineSlice.Text) == 1)
Check("options: boxes and buttons", Ours(panel.CategoryList) == 1 and Ours(panel.Container) == 1 and OurArt(panel.ApplyButton) > 0 and OurArt(panel.CloseButton) > 0 and Ours(panel.SearchBox) == 1 and OurArt(values.Header.DefaultsButton) > 0)
Check("options: nothing on the pages of other addons", OurArt(foreign) == 0 and Alpha(foreign.Left) == 1)
-- The plates of a tab: first the chosen one, then the other
local function Chosen(tab) return Mine(tab, 1).regions[1] and real[Mine(tab, 1).regions[1]].shown, real[Mine(tab, 2).regions[1]].shown end
local a, b = Chosen(panel.GameTab); local c, d = Chosen(panel.AddOnsTab)
Check("options: the tab that is open", Alpha(panel.GameTab.Left) == 0 and a and not b and not c and d)
sealed = true; real[panel.AddOnsTab].keys.selected = true; panel.AddOnsTab:OnSelected(true); sealed = false
c, d = Chosen(panel.AddOnsTab)
Check("options: and changing it", c and not d)
Check("options: categories, only the chosen one lit", Alpha(kindTitle.Background) == 0 and Ours(kindTitle) == 1 and Alpha(first.Texture) == 0 and Mine(first).shown and not Mine(second).shown)
sealed = true; real[second.Texture].shown, real[second.Texture].atlas = true, "Options_List_Hover"; second:UpdateStateInternal(); sealed = false
local hovered = Mine(second).shown
sealed = true; real[second.Texture].atlas = "Options_List_Active"; second:UpdateStateInternal(); sealed = false
Check("options: the cursor does not choose a category, a click does", not hovered and Mine(second).shown)
Check("options: check, slider and arrows", tostring(real[real[line.box].GetCheckedTexture].texture):find("checkbox_checked") and Alpha(line.sliding.Slider.Left) == 0
    and Ours(line.sliding.Slider) == 1 and tostring(real[line.sliding.Slider.Thumb].texture):find("slider_knob") and Alpha(line.next.Background) == 0 and Alpha(line.next.Icon) == 1 and Ours(line.next) == 1)
local function Arrows()
    local up, down
    for _, r in ipairs(real[keys.Button].regions) do
        if real[r].texture == "skin/page_arrow_up" then up = real[r].shown elseif real[r].texture == "skin/page_arrow_down" then down = real[r].shown end
    end
    return up, down
end
local up, down = Arrows()
Check("options: a folded section", Alpha(keys.Button.nameless) == 0 and Ours(keys.Button) == 1 and not up and down)
sealed = true; real[keys.Button.Right].atlas = "Options_ListExpand_Right_Expanded"; keys:EvaluateVisibility(true); sealed = false
up, down = Arrows()
Check("options: and unfolded", up and not down)
sealed = true; keys:Init(); sealed = false
Check("options: keys, also the ones that come later", Alpha(keys.one.TopLeft) == 0 and Ours(keys.one) == 1 and Alpha(real[keys.one].GetHighlightTexture) == 1 and Ours(keys.two) == 1)
Check("options: quality of the graphics", Alpha(quality.NineSlice.TopEdge) == 0 and Mine(quality.NineSlice).level == real[quality].level and Ours(quality.BaseTab) == 2)
Check("quick keybinding", Alpha(quick.BG.TopEdge) == 0 and OurArt(quick.OkayButton) > 0)

-- What shows up over the world
local function Group(key) sealed = true; for _, g in ipairs(M.GROUPS) do if g[1] == key then g[4]() end end; sealed = false end
local function Ready(name)
    local f = Keys(CreateFrame("Frame", name), "background", "bottomArt"); f.Border = Border(f)
    f.enterButton, f.leaveButton = Button(f), Button(f)
    Button(f, name .. "CloseButton", true)
    return f
end
local dungeon, battle = Ready("LFGDungeonReadyDialog"), Ready("PVPReadyDialog")
local wait = CreateFrame("Frame", "QueueStatusFrame"); wait.NineSlice = CreateFrame("Frame", nil, wait)
Group("invites")
for _, f in ipairs({ dungeon, battle }) do
    Check("ready notice: border, buttons and picture", Alpha(f.Border.TopEdge) == 0 and Ours(f) > 0 and Alpha(f.background) == 1 and Alpha(f.bottomArt) == 0
        and OurArt(f.enterButton) > 0 and OurArt(f.leaveButton) > 0 and OurArt(_G[real[f].name .. "CloseButton"]) > 0)
end
Check("the wait in the queue", Alpha(wait.NineSlice) == 0 and Ours(wait) == 1)

local rolls = Window("GroupLootHistoryFrame")
rolls.ClosePanelButton, rolls.CloseButton = rolls.CloseButton, nil
rolls.Timer = Keys(CreateFrame("Frame", nil, rolls), "Background", "Fill", "Border")
local function Roll(parent)
    local r = CreateFrame("Frame", nil, parent); r.BackgroundArtFrame = Keys(CreateFrame("Frame", nil, r), "NameFrame", "BorderFrame"); return r
end
local rolled = Roll(); rolls.PerfectAnimFrame = Roll(rolls)
rolls.ScrollBox = CreateFrame("Frame", nil, rolls); List(rolls, rolled)
Group("rolls")
Check("rolls: the window", Alpha(rolls.NineSlice) == 0 and OurArt(rolls.ClosePanelButton) > 0)
Check("rolls: the time left keeps its colour", Alpha(rolls.Timer.Background) == 0 and Alpha(rolls.Timer.Border) == 0 and Alpha(rolls.Timer.Fill) == 1 and Ours(rolls.Timer) == 1)
for _, r in ipairs({ rolled, rolls.PerfectAnimFrame }) do
    Check("rolls: each item", Alpha(r.BackgroundArtFrame.NameFrame) == 0 and Alpha(r.BackgroundArtFrame.BorderFrame) == 0 and Ours(r.BackgroundArtFrame) == 1)
end

local function MeterWindow(i)
    local w = Keys(CreateFrame("Frame", "DamageMeterSessionWindow" .. i), "Header")
    w.SessionDropdown = Keys(CreateFrame("Button", nil, w), "Background")
    w.MinimizeContainer = Keys(CreateFrame("Frame", nil, w), "Background"); w.MinimizeContainer.ScrollBar = Scroll(w.MinimizeContainer)
    local source = Keys(CreateFrame("Frame", nil, w.MinimizeContainer), "Background"); w.MinimizeContainer.SourceWindow = source
    source.ScrollBar, source.CloseButton = Scroll(source), Button(source, nil, true)
    w.UpdateBackground = function(self) self.MinimizeContainer.Background:SetAlpha(0.4) end
    w.MinimizeContainer.Background:SetAlpha(0.7)
    return w
end
local one, two = MeterWindow(1)
CreateFrame("Frame", "DamageMeter").SetupSessionWindow = function() sealed = false; two = MeterWindow(2); sealed = true end
Group("meter")
local body = one.MinimizeContainer
Check("meter: the window folds with its box", Alpha(one.Header) == 0 and Ours(one) == 1 and Ours(body) == 1 and Ours(one.SessionDropdown) == 1)
Check("meter: takes the opacity chosen for it", Alpha(body.Background) == 0 and Mine(body).alpha == 0.7)
sealed = true; one:UpdateBackground(); sealed = false
Check("meter: also when it changes", Alpha(body.Background) == 0 and Mine(body).alpha == 0.4)
Check("meter: the detail of one player", Alpha(body.SourceWindow.Background) == 0 and Ours(body.SourceWindow) == 1 and OurArt(body.SourceWindow.CloseButton) > 0 and Alpha(body.ScrollBar.Track.Begin) == 0)
sealed = true; DamageMeter:SetupSessionWindow(); sealed = false
Check("meter: a window opened later, and the first only once", Ours(two) == 1 and Ours(one) == 1)

local function HelpTipFrame() local t = Keys(CreateFrame("Frame"), "BG", "GlowTop"); t.OkayButton, t.Arrow = Button(t), Keys(CreateFrame("Frame", nil, t), "Arrow"); return t end
local tips = { [HelpTipFrame()] = true }
local tip, tip2 = next(tips)
HelpTip = { framePool = { EnumerateActive = function() return pairs(tips) end }, Show = function() sealed = false; tip2 = HelpTipFrame(); tips[tip2] = true; sealed = true end }
Keys(CreateFrame("Frame", "BNToastFrame"), "TopEdge", "IconTexture"); Keys(CreateFrame("Frame", "TimeAlertFrame"), "TopEdge")
local ghost = Keys(CreateFrame("Button", "GhostFrame"), "one"); ghost.inside = Keys(CreateFrame("Frame", nil, ghost), "icon")
Group("notices")
Check("tips: the one already there", Ours(tip) == 1)
sealed = true; HelpTip:Show(); sealed = false
for _, t in ipairs({ tip, tip2 }) do
    Check("tips: old and new", Alpha(t.BG) == 0 and Alpha(t.GlowTop) == 0 and Alpha(t.Arrow.Arrow) == 1 and Ours(t) == 1 and OurArt(t.OkayButton) > 0)
end
Check("friends online", Alpha(BNToastFrame.TopEdge) == 0 and Alpha(BNToastFrame.IconTexture) == 1 and Ours(BNToastFrame) == 1 and Ours(TimeAlertFrame) == 1)
Check("return to the graveyard", Alpha(ghost.one) == 0 and Alpha(ghost.inside.icon) == 1 and Ours(ghost) == 1 and OurArt(ghost) > 0)

local swing = Keys(CreateFrame("Frame", "SwingTimerMainHandFrame"), "Background", "Border")
swing.ApplyRangePresentation = function(self) self.Background:SetAlpha(0.4) self.Border:SetAlpha(0.4) end
local function CountBar(i) local n = "TimerTrackerTimer" .. i .. "StatusBar"; _G[n .. "Border"] = CreateFrame("StatusBar", n):CreateTexture() end
CountBar(1)
TimerTracker_StartTimerOfType = function() sealed = false; CountBar(2); sealed = true end
Group("bars")
Check("swing timer", Alpha(swing.Background) == 0 and Alpha(swing.Border) == 0 and Mine(swing).alpha == 1)
sealed = true; swing:ApplyRangePresentation(); TimerTracker_StartTimerOfType(); sealed = false
Check("swing timer: dims when out of reach", Alpha(swing.Background) == 0 and Alpha(swing.Border) == 0 and Mine(swing).alpha == 0.4)
Check("countdowns: old and new", Alpha(TimerTrackerTimer1StatusBarBorder) == 0 and Ours(TimerTrackerTimer1StatusBar) == 1 and Alpha(TimerTrackerTimer2StatusBarBorder) == 0 and Ours(TimerTrackerTimer2StatusBar) == 1)

local zone = CreateFrame("Frame", "BattlefieldMapFrame"); local rim = Keys(CreateFrame("Frame", nil, zone), "TopLeft", "Right", "CloseButtonBorder")
zone.BorderFrame, rim.CloseButton = rim, Button(rim, nil, true)
local zoneTab = Keys(CreateFrame("Button", "BattlefieldMapTab"), "Left", "Middle", "Right")
Load("Blizzard_BattlefieldMap")
Check("zone map: the border, without covering the map", Alpha(rim.TopLeft) == 0 and Alpha(rim.Right) == 0 and Alpha(rim.CloseButtonBorder) == 0 and Mine(rim).backdrop.bgFile == nil and OurArt(rim.CloseButton) > 0)
Check("zone map: its tab", Alpha(zoneTab.Left) == 0 and Ours(zoneTab) == 1)

local clock = Window("TimeManagerFrame"); TimeManagerGlobe = clock:CreateTexture()
CreateFrame("Frame", "StopwatchFrame"):CreateTexture()
Load("Blizzard_TimeManager")
Check("clock and stopwatch", Alpha(clock.NineSlice) == 0 and Alpha(TimeManagerGlobe) == 1 and Ours(StopwatchFrame) == 1)
Check("stops listening once all have loaded", not events.ADDON_LOADED)

Check("no errors", errors == 0)
Check("the game's frames were not written on, moved, resized or shown: " .. table.concat(broken, ", "), #broken == 0)

-- A client without some of these windows
errors = 0
for _, name in ipairs({ "FriendsFrame", "AddFriendFrame", "TradeFrame", "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "MenuStyle1Mixin", "MenuStyle2Mixin", "ClassTrainerFrame",
    "CharacterFrame", "PaperDollFrame", "ReputationFrame", "CurrencyTransferLog", "StackSplitFrame", "ReadyCheckListenerFrame", "LFDRoleCheckPopup", "CommunitiesFrame", "CommunitiesGuildLogFrame", "InspectFrame", "MacroFrame",
    "MacroPopupFrame", "DressUpFrame", "CollectionsJournal", "AuctionHouseFrame", "AddonList", "TimeManagerFrame", "StopwatchFrame",
    "PlayerSpellsFrame", "ClassTalentLoadoutCreateDialog", "ProfessionsFrame", "ProfessionsBookFrame", "ProfessionsCustomerOrdersFrame",
    "LFGParentFrame", "PVEFrame", "LFGListInviteDialog", "AchievementFrame", "LegacySystemFrame", "CalendarFrame", "SettingsPanel", "QuickKeybindFrame",
    "LFGDungeonReadyDialog", "PVPReadyDialog", "QueueStatusFrame", "GroupLootHistoryFrame", "DamageMeter", "DamageMeterSessionWindow1", "DamageMeterSessionWindow2", "HelpTip", "BNToastFrame", "TimeAlertFrame",
    "GhostFrame", "SwingTimerMainHandFrame", "TimerTrackerTimer1StatusBar", "TimerTrackerTimer2StatusBar", "TimerTracker_StartTimerOfType", "BattlefieldMapFrame", "BattlefieldMapTab" }) do _G[name] = nil end
for _, g in ipairs(M.GROUPS) do for i = 5, #g, 2 do loaded[g[i]] = true end end
M:OnEnable()
Check("missing windows are skipped", errors == 0)

os.exit(failed == 0 and 0 or 1)
