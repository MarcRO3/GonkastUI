local _, ns = ...

-- Dresses the game's own windows in the skin. The game keeps its frames, buttons and scripts:
-- only its art goes transparent, and ours is added on top.
-- What is ours is remembered here and never written on the game's frames, which its secure code reads.
local C = ns.Canvas
local Dress = {}
ns.Dress = Dress

local done = setmetatable({}, { __mode = "k" })
local tabs = setmetatable({}, { __mode = "k" })
local WHITE, DIM = { 1, 1, 1 }, { 0.55, 0.55, 0.55 }
local ART = {
    button = { "Left", "Middle", "Center", "Right", "LeftSeparator", "RightSeparator" },
    edit = {
        "Left", "Middle", "Right", "Mid", "left", "middle", "right", "NineSlice",
        "TopLeftBorder", "TopRightBorder", "TopBorder", "BottomLeftBorder", "BottomRightBorder",
        "BottomBorder", "LeftBorder", "RightBorder", "MiddleBorder",
        "IconSelectorPopupNameLeft", "IconSelectorPopupNameMiddle", "IconSelectorPopupNameRight",
    },
    text = {
        "TopLeftTex", "TopTex", "TopRightTex", "LeftTex", "MiddleTex", "RightTex",
        "BottomLeftTex", "BottomTex", "BottomRightTex",
    },
    tab = {
        "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive",
        "LeftHighlight", "MiddleHighlight", "RightHighlight",
    },
    key = {
        "TopLeft", "TopRight", "BottomLeft", "BottomRight", "TopMiddle", "MiddleLeft", "MiddleRight", "BottomMiddle", "MiddleMiddle",
    },
    pieces = { "Begin", "Middle", "End" },
    glow = {
        "BG", "GlowTopLeft", "GlowTopRight", "GlowBottomLeft", "GlowBottomRight", "GlowTop", "GlowBottom", "GlowLeft", "GlowRight",
    },
    border = {
        "Bg", "Center", "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
        "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder",
    },
    lines = {
        "InsetBorderTopLeft", "InsetBorderTopRight", "InsetBorderBottomLeft", "InsetBorderBottomRight",
        "InsetBorderTop", "InsetBorderLeft", "InsetBorderRight",
        "InsetBorderTopLeft2", "InsetBorderBottomLeft2", "InsetBorderLeft2",
    },
}

local function Usable(frame)
    if not (frame and frame.IsForbidden) or frame:IsForbidden() then return false end
    return not (frame.IsProtected and frame:IsProtected() and InCombatLockdown())
end

-- True only the first time, so a window can be gone over again each time it opens
local function First(frame)
    if done[frame] or not Usable(frame) then return false end
    done[frame] = true
    return true
end

local function Fade(region)
    if region and region.SetAlpha then region:SetAlpha(0) end
end

local function FadeKeys(frame, keys)
    for _, key in ipairs(keys) do Fade(frame[key]) end
end

local function FadeTextures(frame)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" then Fade(region) end
    end
end

-- For a piece that has no name, by the picture it shows
local function FadeAtlas(frame, atlas)
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:GetObjectType() == "Texture" and region:GetAtlas() == atlas then Fade(region) end
    end
end

local function FadeStates(button)
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
        Fade(button[get] and button[get](button))
    end
end

local function Below(frame) return math.max(0, frame:GetFrameLevel() - 1) end

local function Backdrop(parent, level, bg, border, edge, inset, tile)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetFrameLevel(level)
    f:SetBackdrop({
        bgFile = bg and C.SkinTga(bg), edgeFile = C.SkinTga(border),
        tile = true, tileSize = tile, edgeSize = edge,
        insets = { left = inset, right = inset, top = inset, bottom = inset },
    })
    return f
end

local function Around(f, region, grow)
    f:SetPoint("TOPLEFT", region, "TOPLEFT", -grow, grow)
    f:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", grow, -grow)
    return f
end

-- Goes under everything in the window, a level below it
local function Panel(parent, region, edge, grow)
    local level = Below(parent)
    local shadow = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    shadow:SetFrameLevel(math.max(0, level - 1))
    shadow:SetPoint("TOPLEFT", region, "TOPLEFT", -grow - 18, grow + 16)
    shadow:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", grow + 18, -grow - 22)
    shadow:SetBackdrop({ edgeFile = C.WINDOW_SHADOW, edgeSize = 36 })
    shadow:SetAlpha(C.ShadowAlpha())
    return Around(Backdrop(parent, level, "window_bg", "window_border", edge, 7, 192), region, grow)
end

-- A sunken box behind the contents of a frame, at its own level so the text stays on top.
-- A hollow one is only the border, for frames that lie over the contents instead of under them
local function Box(frame, edge, grow, hollow)
    local bg = not hollow and "inset_bg" or nil
    return Around(Backdrop(frame, frame:GetFrameLevel(), bg, "inset_border", edge, 3, 128), frame, grow or 0)
end

local function Single(button, widget, state, layer)
    local art = (ns.GetConfig("OptionsArt") or {})[widget]
    local e = art and art[state]
    if not e then return end
    local t = button:CreateTexture(nil, layer)
    t:SetTexture(C.SkinFile("options\\" .. widget .. "_" .. state .. ".tga"))
    t:SetTexCoord(e.l, e.r, e.t, e.b)
    t:SetAllPoints(button)
    if layer == "HIGHLIGHT" then t:SetBlendMode("ADD") end
    return t
end

-- Pressed and disabled looks. The game's scripts stay: these are added to them
local function States(button, base, pushed)
    if not base then return end
    local function Able()
        local on = button:IsEnabled()
        base:SetDesaturated(not on)
        base:SetAlpha(on and 1 or 0.55)
    end
    local function Press(on)
        if pushed then pushed:SetShown(on) end
    end
    Press(false)
    button:HookScript("OnMouseDown", function() if button:IsEnabled() then Press(true) end end)
    button:HookScript("OnMouseUp", function() Press(false) end)
    button:HookScript("OnHide", function() Press(false) end)
    button:HookScript("OnEnable", Able)
    button:HookScript("OnDisable", function() Press(false) Able() end)
    Able()
end

local function LongArt(button, widget)
    local base = C.Long(button, button, widget, "base", "BACKGROUND", 1)
    local pushed = C.Long(button, button, widget, "pushed", "BACKGROUND", 2)
    local hover = C.Long(button, button, widget, "hover_add", "HIGHLIGHT")
    if hover then hover:SetBlendMode("ADD") end
    States(button, base, pushed)
end

Dress.Button = function(button, primary)
    if not button or not First(button) then return end
    FadeKeys(button, ART.button)
    FadeStates(button)
    LongArt(button, primary and "action_btn_primary" or "action_btn_secondary")
end

local function Glow(row)
    local glow = row:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints(row)
    glow:SetColorTexture(1, 1, 1, 0.08)
end

-- A row of a list on a plain box. Its own light for the cursor goes when it is the same picture
Dress.Row = function(row, art, light)
    if not art or not First(row) then return end
    Fade(art)
    Fade(light)
    Box(row, 10, -1)
    if light then Glow(row) end
end

-- The titles of a list that fold it. Their art has no name, and shows twice: once for the cursor
Dress.Fold = function(row)
    if not (row.StateIcon or row.CollapseButton) or not First(row) then return end
    FadeAtlas(row, "common-button-list-collapseExpand")
    if not row.CollapseButton then return LongArt(row, "action_btn_secondary") end
    -- The text and the arrow of these sit where a button has its rivets: a plain box instead
    Box(row, 10)
    Glow(row)
end

Dress.Close = function(button)
    if not button or not First(button) then return end
    FadeStates(button)
    local base = Single(button, "close_button_x", "base", "ARTWORK")
    local pushed = Single(button, "close_button_x", "pushed", "OVERLAY")
    Single(button, "close_button_x", "hover_add", "HIGHLIGHT")
    States(button, base, pushed)
end

-- The game shows and hides these textures by itself, so ours take their place
Dress.Check = function(check)
    if not check or not First(check) then return end
    local art = ns.GetConfig("OptionsArt") or {}
    for get, widget in pairs({
        GetNormalTexture = "checkbox_unchecked", GetPushedTexture = "checkbox_unchecked",
        GetCheckedTexture = "checkbox_checked", GetDisabledCheckedTexture = "checkbox_checked",
    }) do
        local t, e = check[get] and check[get](check), art[widget] and art[widget].base
        if t and e then
            t:SetTexture(C.SkinFile("options\\" .. widget .. "_base.tga"))
            t:SetTexCoord(e.l, e.r, e.t, e.b)
            t:SetDesaturated(get == "GetDisabledCheckedTexture")
        end
    end
end

Dress.Edit = function(edit)
    if not edit or not First(edit) then return end
    FadeKeys(edit, ART.edit)
    -- The middle of the money boxes only has a global name
    local name = edit:GetName()
    if name then Fade(_G[name .. "Middle"]) end
    Box(edit, 10, 3)
end

Dress.Dropdown = function(drop)
    if not drop or not First(drop) then return end
    Fade(drop.Background)
    if drop.Arrow then
        Fade(drop.Arrow)
        LongArt(drop, "dropdown_box")
    else
        LongArt(drop, "action_btn_secondary")
    end
end

Dress.Inset = function(inset)
    if not inset or not First(inset) then return end
    -- Collections keep their wood: the names of what you lack are dark brown, made to be read on it
    local hollow = inset.BackgroundTile or (inset.Bg and not inset.Bg:IsShown())
    Fade(inset.Bg)
    Fade(inset.Background)
    Fade(inset.NineSlice)
    Box(inset, 14, 0, hollow)
end

-- For a picture worth keeping (the class behind the talents, the trade behind a recipe):
-- only its frame changes, for a border just over the picture. Answers true the time it does it
Dress.Picture = function(frame, region, atlas, edge, grow)
    if not frame or not First(frame) then return end
    Fade(frame.NineSlice)
    if atlas then FadeAtlas(frame, atlas) end
    Around(Box(frame, edge or 14, 0, true), region or frame, grow or 0):SetFrameLevel(frame:GetFrameLevel() + 1)
    return true
end

-- The border of the window once more, over a page whose picture reaches the edges
Dress.Rim = function(page, window)
    if not page or not First(page) then return end
    Around(Backdrop(page, page:GetFrameLevel() + 1, nil, "window_border", 28, 7, 192), window, 5)
end

-- The title on top of a dialog, which is taller than what shows
Dress.Banner = function(header)
    if not header or not First(header) then return end
    FadeKeys(header, { "LeftBG", "RightBG", "CenterBG" })
    local plate = CreateFrame("Frame", nil, header)
    plate:SetFrameLevel(header:GetFrameLevel())
    plate:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -6)
    plate:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 6)
    C.Long(plate, plate, "action_btn_secondary", "base", "BACKGROUND")
end

-- The box the game gives to notes and long texts
Dress.Note = function(note)
    if not note or not First(note) then return end
    Fade(note.NineSlice)
    Box(note, 12, 0, note.backdropColorAlpha == 0)
end

Dress.Text = function(scroll)
    if not scroll or not First(scroll) then return end
    FadeKeys(scroll, ART.text)
    Box(scroll, 12, 4)
end

Dress.Header = function(header)
    if not header or not First(header) then return end
    Fade(header.Background)
    Fade(header.TopTileStreaks)
end

-- A small square button with only an icon on it
Dress.Square = function(button)
    if not button or not First(button) then return end
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
        Fade(button[get] and button[get](button))
    end
    Box(button, 10)
end

-- For art without a name of its own: everything drawn on the frame goes, and a box takes its place
Dress.Plain = function(frame, edge, grow)
    if not frame or not First(frame) then return end
    FadeTextures(frame)
    return Box(frame, edge or 12, grow)
end

-- `under`: the frame to put ours in, when the border itself lies over the contents
Dress.Border = function(border, grow, under)
    if not border or not First(border) then return end
    FadeKeys(border, ART.border)
    Panel(under or border, border, 26, grow or 0)
end

local function SyncTab(tab)
    local t = tabs[tab]
    if not t then return end
    -- The ones of the options window change their picture instead of showing another
    local on = tab.selected
    if tab.LeftActive then on = tab.LeftActive:IsShown() end
    on = on and true or false
    if t.on then t.on:SetShown(on) end
    if t.off then t.off:SetShown(not on) end
end

local hooked
local function HookTabs()
    if hooked then return end
    hooked = true
    for _, name in ipairs({ "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PanelTemplates_SetDisabledTabState" }) do
        if _G[name] then hooksecurefunc(name, SyncTab) end
    end
end

Dress.Tab = function(tab)
    if tab and tab.squareMode then return Dress.SquareTab(tab) end
    if not tab or not First(tab) then return end
    HookTabs()
    FadeKeys(tab, ART.tab)
    -- Tabs that hang under a window are taller than what shows. Their text sits high, and low on the chosen one
    local function Plate(widget, top, bottom)
        local plate = CreateFrame("Frame", nil, tab)
        plate:SetFrameLevel(tab:GetFrameLevel())
        plate:SetPoint("TOPLEFT", tab, "TOPLEFT", 1, -top)
        plate:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -1, bottom)
        return C.Long(plate, plate, widget, "base", "BACKGROUND")
    end
    local up = tab.isTabOnTop or tab.isTopTab
    if tab.selectedLeftTexture then
        -- Much taller than what shows, with the text at the bottom
        tabs[tab] = { on = Plate("action_btn_primary", 13, 0), off = Plate("action_btn_secondary", 15, 0) }
        hooksecurefunc(tab, "OnSelected", SyncTab)
    else
        tabs[tab] = {
            on = Plate("action_btn_primary", up and 1 or 5, up and 0 or 1),
            off = Plate("action_btn_secondary", 1, up and 0 or 6),
        }
    end
    if tab.SetTabSelected then hooksecurefunc(tab, "SetTabSelected", SyncTab) end
    SyncTab(tab)
end

-- A tab over its window, taller than what shows
Dress.Low = function(tab)
    if not tab or not First(tab) then return end
    FadeKeys(tab, ART.button)
    FadeStates(tab)
    local plate = CreateFrame("Frame", nil, tab)
    plate:SetFrameLevel(tab:GetFrameLevel())
    plate:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -8)
    plate:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 1)
    C.Long(plate, plate, "action_btn_secondary", "base", "BACKGROUND")
end

-- What has a bright border when it is the chosen one.
-- Tabs with only an icon: the icon is the game's; the chosen one has a bright border
local sides = setmetatable({}, { __mode = "k" })
local function SyncSide(tab)
    local box = sides[tab]
    if not box then return end
    local mark, on = tab.SelectedTexture or tab.SquareBackgroundActive, tab.selected
    if mark then on = mark:IsShown() end
    local c = on and C.Color("title") or DIM
    box:SetBackdropBorderColor(c[1], c[2], c[3])
end

Dress.SideTab = function(tab)
    if not tab then return end
    if First(tab) then
        Fade(tab.Background)
        Fade(tab.SelectedTexture)
        local box = Backdrop(tab, tab:GetFrameLevel(), "inset_bg", "inset_border", 12, 3, 128)
        box:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -1)
        box:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -6, 1)
        sides[tab] = box
        if tab.SetChecked then hooksecurefunc(tab, "SetChecked", SyncSide) end
    end
    SyncSide(tab)
end

-- The ones of the spellbook. The tab is wider than its icon
Dress.SquareTab = function(tab)
    if not First(tab) then return end
    FadeKeys(tab, ART.tab)
    FadeKeys(tab, { "SquareBackground", "SquareBackgroundActive", "SquareBackgroundActiveGlow" })
    sides[tab] = Around(Backdrop(tab, tab:GetFrameLevel(), "inset_bg", "inset_border", 12, 3, 128), tab.Icon, 5)
    if tab.SetTabSelected then hooksecurefunc(tab, "SetTabSelected", SyncSide) end
    SyncSide(tab)
end

-- A list where the game changes the picture of a row to show it is the chosen one
Dress.Choice = function(row)
    if First(row) then
        FadeStates(row)
        sides[row] = Box(row, 10)
        Glow(row)
        if row.SetSelected then hooksecurefunc(row, "SetSelected", SyncSide) end
    end
    SyncSide(row)
end

-- Where only the chosen one has a picture: ours shows with it. The light of the cursor was the same picture
Dress.Lit = function(row, art, atlas, method)
    if not art or not First(row) then return end
    Fade(art)
    Glow(row)
    local box = Box(row, 8)
    local c = C.Color("title") or WHITE
    box:SetBackdropBorderColor(c[1], c[2], c[3])
    local function Sync() box:SetShown(art:IsShown() and art:GetAtlas() == atlas) end
    if row[method] then hooksecurefunc(row, method, Sync) end
    Sync()
end

-- The small ones of the guild window: the game already lights the chosen one
Dress.IconTab = function(tab)
    if not tab or not First(tab) then return end
    for _, region in ipairs({ tab:GetRegions() }) do
        if region:GetObjectType() == "Texture" and region:GetDrawLayer() == "BORDER" then Fade(region) end
    end
    Box(tab, 10, 4)
end

local function Stepper(button, arrow)
    if not button then return end
    Fade(button.Texture)
    local t = button:CreateTexture(nil, "ARTWORK")
    if not C.ApplyTexture(t, arrow) then return end
    t:SetSize(14, 9)
    t:SetPoint("CENTER")
end

-- The titles of the options that fold what is under them. The arrow was part of their art
Dress.Section = function(section)
    local button = section.Button
    local mark = button and button.Right
    if not (mark and section.EvaluateVisibility) or not First(button) then return end
    FadeTextures(button)
    Glow(button)
    -- The button is taller than its row and goes under the next one
    local box = Backdrop(button, button:GetFrameLevel(), "inset_bg", "inset_border", 10, 3, 128)
    box:SetPoint("TOPLEFT", button, "TOPLEFT", 0, -1)
    box:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 5)
    local function Arrow(name)
        local t = button:CreateTexture(nil, "OVERLAY")
        C.ApplyTexture(t, name)
        t:SetSize(14, 9)
        t:SetPoint("RIGHT", button, "RIGHT", -20, 2)
        return t
    end
    local open, closed = Arrow("skin/page_arrow_up"), Arrow("skin/page_arrow_down")
    local function Sync()
        local on = mark:GetAtlas() == "Options_ListExpand_Right_Expanded"
        open:SetShown(on)
        closed:SetShown(not on)
    end
    hooksecurefunc(section, "EvaluateVisibility", Sync)
    Sync()
end

-- The tips that point at something new. Their arrow stays: the game turns it to where it points
Dress.Tip = function(tip)
    if not First(tip) then return end
    FadeKeys(tip, ART.glow)
    Box(tip, 12)
    Dress.Button(tip.OkayButton)
end

-- The notices of friends that come and go
Dress.Toast = function(toast)
    if not toast or not First(toast) then return end
    FadeKeys(toast, ART.border)
    Box(toast, 12)
end

-- The buttons with a key on them. Their two lights, for the cursor and for the one waiting for a key, stay
Dress.Key = function(button)
    if not First(button) then return end
    FadeKeys(button, ART.key)
    Box(button, 10)
end

-- The arrows at the sides of a dropdown
Dress.Step = function(button, edge)
    if not button or not First(button) then return end
    Fade(button.Background)
    Box(button, edge or 10)
end

Dress.Slider = function(slider)
    if not First(slider) then return end
    FadeKeys(slider, ART.button)
    local plate = CreateFrame("Frame", nil, slider)
    plate:SetFrameLevel(slider:GetFrameLevel())
    plate:SetPoint("TOPLEFT", slider, "TOPLEFT", 0, -2)
    plate:SetPoint("BOTTOMRIGHT", slider, "BOTTOMRIGHT", 0, 3)
    C.Long(plate, plate, "slider_track", "base", "BACKGROUND")
    -- The game moves this one and dims it by itself, so ours takes its place
    local e = ((ns.GetConfig("OptionsArt") or {}).slider_knob or {}).base
    if not e then return end
    slider.Thumb:SetTexture(C.SkinFile("options\\slider_knob_base.tga"))
    slider.Thumb:SetTexCoord(e.l, e.r, e.t, e.b)
    slider.Thumb:SetDrawLayer("OVERLAY")
end

-- A small button that shrinks or hides its window
Dress.Shrink = function(button, arrow)
    if not button or not First(button) then return end
    FadeStates(button)
    Box(button, 8, -2)
    Stepper(button, arrow or "skin/page_arrow_down")
end

Dress.Resize = function(frame)
    if not frame then return end
    Dress.Shrink(frame.MaximizeButton, "skin/page_arrow_up")
    Dress.Shrink(frame.MinimizeButton)
end

-- Art whose opacity the game changes as it goes (the player chooses it, or a target is out of reach):
-- the art stays unseen and our box takes the opacity meant for it
Dress.Follow = function(owner, method, art, box)
    local function Sync()
        box:SetAlpha(art[1]:GetAlpha())
        for _, region in ipairs(art) do Fade(region) end
    end
    if owner[method] then hooksecurefunc(owner, method, Sync) end
    Sync()
end

Dress.Scroll = function(bar)
    if not bar or not First(bar) then return end
    Fade(bar.Background)
    local track, thumb = bar.Track, bar.Track.Thumb
    FadeKeys(track, ART.pieces)
    FadeKeys(thumb, ART.pieces)
    local back = track:CreateTexture(nil, "BACKGROUND")
    back:SetPoint("TOPLEFT", track, "TOPLEFT", 1, 0)
    back:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", -1, 0)
    back:SetColorTexture(0, 0, 0, 0.45)
    local grip = thumb:CreateTexture(nil, "OVERLAY")
    grip:SetPoint("TOPLEFT", thumb, "TOPLEFT", 1, 0)
    grip:SetPoint("BOTTOMRIGHT", thumb, "BOTTOMRIGHT", -1, 0)
    C.PaintLine(grip)
    local glow = thumb:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints(grip)
    glow:SetColorTexture(1, 1, 1, 0.25)
    Stepper(bar.Back, "skin/page_arrow_up")
    Stepper(bar.Forward, "skin/page_arrow_down")
end

-- A medallion behind a round portrait
Dress.Ring = function(window, portrait, level)
    if not (window and portrait) or not First(portrait) then return end
    local f = CreateFrame("Frame", nil, window)
    f:SetFrameLevel(math.max(0, level))
    f:SetPoint("CENTER", portrait, "CENTER")
    f:SetSize(78, 78)
    local ring = f:CreateTexture(nil, "ARTWORK", nil, -8)
    ring:SetAllPoints(f)
    C.ApplyTexture(ring, "skin/06_circular_medallion")
end

local function Title(fs)
    if not (fs and fs.SetTextColor) then return end
    local c = C.Color("title") or WHITE
    fs:SetTextColor(c[1], c[2], c[3])
end

Dress.Window = function(window, portrait)
    if not window or not First(window) then return end
    Fade(window.NineSlice)
    Fade(window.Bg)
    Fade(window.TopTileStreaks)
    Panel(window, window, 28, 5)
    Title(window.TitleContainer and window.TitleContainer.TitleText)
    Dress.Close(window.CloseButton)
    Dress.Inset(window.Inset)
    local box = window.PortraitContainer
    if portrait and box and box.portrait then Dress.Ring(window, box.portrait, Below(box)) end
end

local function IsClose(button)
    local t = button.GetNormalTexture and button:GetNormalTexture()
    return t and t.GetAtlas and t:GetAtlas() == "RedButton-Exit"
end

-- What each piece is, by the parts every template of the game gives it
local function Piece(f)
    local kind = f:GetObjectType()
    if kind == "EditBox" then return Dress.Edit end
    if kind == "ScrollFrame" then return f.TopLeftTex and Dress.Text end
    if kind == "CheckButton" then return f.IconOverlay and Dress.IconTab or (f.Text or f.HoverBackground) and Dress.Check end
    if kind == "Slider" then return f.Left and f.Thumb and Dress.Slider end
    if f.SetFillToInterior and f.SelectedTexture then return Dress.SideTab end
    if f.LeftActive and f.RightActive or f.selectedLeftTexture then return Dress.Tab end
    if f.Background and f.Text and (f.Arrow or f.ResetButton) then return Dress.Dropdown end
    if kind == "Button" and f.Left and f.Right and (f.Middle or f.Center) then return Dress.Button end
    if kind == "Button" and f.TopLeft and f.MiddleMiddle then return Dress.Key end
    if kind == "Button" and f.Background and f.Icon and f.normalAtlas then return Dress.Step end
    if kind == "Button" and IsClose(f) then return Dress.Close end
    if f.Track and f.Track.Thumb then return Dress.Scroll end
    if f.layoutType == "Dialog" then return Dress.Border end
    if f.layoutType == "TooltipDefaultLayout" then return f.NineSlice and Dress.Note end
    if f.LeftBG and f.RightBG and f.CenterBG then return Dress.Banner end
    if f.MaximizeButton and f.MinimizeButton then return Dress.Resize end
    if f.Background and f.TopTileStreaks then return Dress.Header end
    if f.Bg and f.BorderTopLeft and f.BorderBottomRight then return Dress.Plain end
    if f.NineSlice and f.Bg then return f.TitleContainer and Dress.Window or Dress.Inset end
    if f.NineSlice and f.Background then return Dress.Inset end
end

-- Goes over everything inside a window. The rows of a list are left alone: the game reuses them
Dress.Inside = function(frame, depth)
    depth = depth or 0
    if depth > 7 or not Usable(frame) then return end
    for _, child in ipairs({ frame:GetChildren() }) do
        if not child:IsForbidden() then
            local dress = not done[child] and Piece(child)
            if dress then dress(child) end
            if child.InsetBorderTopLeft and Usable(child) then FadeKeys(child, ART.lines) end
            if not child.ScrollTarget then Dress.Inside(child, depth + 1) end
        end
    end
end

Dress.Fade, Dress.First, Dress.Glow, Dress.Box, Dress.Panel, Dress.Title = Fade, First, Glow, Box, Panel, Title
Dress.FadeTextures, Dress.FadeAtlas = FadeTextures, FadeAtlas
