local _, ns = ...

local M = ns:NewModule("Windows")
M.label = "Game windows"
M.standDowns = { "ElvUI", "Aurora", "NDui", "Skinner" }
M.defaults = { profile = { popups = true, menus = true, friends = true, trade = true, trainer = true } }

local C = ns.Canvas
local Dress = ns.Dress

-- Opens again and again with more inside each time, so it is gone over every time
local function OnOpen(frame, fn)
    fn(frame)
    frame:HookScript("OnShow", fn)
end

local function Popups()
    for i = 1, 4 do
        local popup = _G["StaticPopup" .. i]
        local bg = popup and popup.BG
        if bg and Dress.First(popup) then
            Dress.Fade(bg.Top)
            Dress.Fade(bg.Bottom)
            -- Inside BG and not in the popup, which measures its own children to know its size
            Dress.Panel(bg, bg, 26, 0)
            Dress.Close(popup.CloseButton)
            for n = 1, 4 do
                local button = popup.ButtonContainer and popup.ButtonContainer["Button" .. n]
                Dress.Button(button, n == 1)
            end
            Dress.Button(popup.ExtraButton)
            Dress.Edit(popup.EditBox)
            Dress.Dropdown(popup.Dropdown)
            if popup.MoneyInputFrame then Dress.Inside(popup.MoneyInputFrame) end
        end
    end
end

-- The game keeps a few menu frames and lends them out: ours stays on each one and hides with it,
-- since the next menu to use the frame may have another look
local menus = setmetatable({}, { __mode = "k" })
local BACKGROUNDS = { ["common-dropdown-bg"] = true, ["common-dropdown-c-bg"] = true }

local function Menu(menu)
    local found
    for _, region in ipairs({ menu:GetRegions() }) do
        if region:GetObjectType() == "Texture" and BACKGROUNDS[region:GetAtlas() or ""] then
            region:SetAlpha(0)
            found = true
        end
    end
    if not found then return end
    local plate = menus[menu]
    if not plate then
        plate = CreateFrame("Frame", nil, menu)
        C.Plate(plate, "tooltip_thin", 18, 5)
        C.SizePlate(plate, 1)
        plate.stone:SetVertexColor(0.62, 0.62, 0.62)
        plate:SetScript("OnHide", plate.Hide)
        menus[menu] = plate
    end
    plate:ClearAllPoints()
    plate:SetPoint("TOPLEFT", menu, "TOPLEFT", -3, 3)
    plate:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", 3, 2)
    plate:SetFrameLevel(menu:GetFrameLevel())
    plate:Show()
end

local function Menus()
    for _, name in ipairs({ "MenuStyle1Mixin", "MenuStyle2Mixin" }) do
        local style = _G[name]
        if style and style.Generate then hooksecurefunc(style, "Generate", Menu) end
    end
end

local function Friends()
    if FriendsFrame then
        OnOpen(FriendsFrame, function(frame)
            Dress.Window(frame)
            if FriendsFrameIcon then Dress.Ring(frame, FriendsFrameIcon, frame:GetFrameLevel()) end
            local title = FriendsFrameTitleText
            if title then title:SetTextColor(unpack(C.Color("title"))) end
            Dress.Plain(FriendsFrameBattlenetFrame, 12)
            Dress.Inside(frame)
        end)
    end
    if AddFriendFrame then
        OnOpen(AddFriendFrame, function(frame)
            Dress.Border(frame.Border)
            Dress.Close(frame.CloseButton)
            Dress.Button(frame.InfoFrame and frame.InfoFrame.OkayButton, true)
            Dress.Button(AddFriendEntryFrameAcceptButton, true)
            Dress.Button(AddFriendEntryFrameCancelButton)
            Dress.Inside(frame)
        end)
    end
    if BattleNetInviteFrame then OnOpen(BattleNetInviteFrame, function(frame) Dress.Inside(frame) end) end
end

local function Trade()
    if not TradeFrame then return end
    OnOpen(TradeFrame, function(frame)
        Dress.Window(frame, true)
        local other = frame.RecipientOverlay
        if other then
            Dress.Fade(other.portraitFrame)
            Dress.Ring(frame, other.portrait, other:GetFrameLevel() - 1)
        end
        for _, name in ipairs({ "TradeRecipientBotLeftCorner", "TradeRecipientLeftBorder", "TradeRecipientBG",
            "TradeRecipientMoneyBgLeft", "TradeRecipientMoneyBgMiddle", "TradeRecipientMoneyBgRight" }) do
            Dress.Fade(_G[name])
        end
        -- The slots stay as they are: what shows that someone has accepted is drawn under them
        for i = 1, 7 do
            Dress.Fade(_G["TradePlayerItem" .. i .. "NameFrame"])
            Dress.Fade(_G["TradeRecipientItem" .. i .. "NameFrame"])
        end
        Dress.Button(TradeFrameTradeButton, true)
        Dress.Inside(frame)
    end)
end

local function TrainerRow(row)
    if not Dress.First(row) then return end
    if row.LeftPiece then
        Dress.Fade(row.LeftPiece)
        Dress.Fade(row.CenterPiece)
        Dress.Fade(row.RightPiece)
    elseif row.icon and row.GetNormalTexture then
        Dress.Fade(row:GetNormalTexture())
    else
        return
    end
    Dress.Box(row, 12, -1)
end

local function Trainer()
    local frame = ClassTrainerFrame
    if not frame then return end
    local list = frame.ScrollBox
    local function Rows()
        if list and list.ForEachFrame and list:GetView() then list:ForEachFrame(TrainerRow) end
    end
    if list and list.Update then hooksecurefunc(list, "Update", Rows) end
    OnOpen(frame, function()
        Dress.Window(frame, true)
        Dress.Fade(frame.BG)
        Dress.Fade(ClassTrainerFrameMoneyBg)
        for _, part in ipairs({ "Left", "Middle", "Right" }) do Dress.Fade(_G["ClassTrainerStatusBar" .. part]) end
        Dress.Button(frame.TrainButton, true)
        if frame.skillStepButton then TrainerRow(frame.skillStepButton) end
        Dress.Inside(frame)
        Rows()
    end)
end

M.GROUPS = {
    { "popups", "Confirmation messages", "Delete, leave the group, accept a summon...", Popups },
    { "menus", "Menus", "Right-click menus and drop-down lists", Menus },
    { "friends", "Friends", "Friends, raid and quick join", Friends },
    { "trade", "Trade", "Trading with another player", Trade },
    { "trainer", "Trainers", "Class and profession trainers", Trainer, "Blizzard_TrainerUI" },
}

M.OnEnable = function(self)
    local waiting = {}
    for _, group in ipairs(M.GROUPS) do
        local key, fn, addon = group[1], group[4], group[5]
        if self.db.profile[key] ~= false then
            if addon and not C_AddOns.IsAddOnLoaded(addon) then
                waiting[addon] = fn
            else
                -- One window that changed in a patch must not leave the others undressed
                securecallfunction(fn)
            end
        end
    end
    if not next(waiting) then return end
    self:RegisterEvent("ADDON_LOADED", function(_, addon)
        local fn = waiting[addon]
        if not fn then return end
        waiting[addon] = nil
        if not next(waiting) then self:UnregisterEvent("ADDON_LOADED") end
        securecallfunction(fn)
    end)
end
