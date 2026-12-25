local _, ns = ...

local M = ns:NewModule("Windows")
M.label = "Game windows"
M.standDowns = { "ElvUI", "Aurora", "NDui", "Skinner" }
M.defaults = { profile = { popups = true, menus = true, friends = true, trade = true, trainer = true,
    prompts = true, guild = true, inspect = true, macros = true, dressup = true, collections = true,
    auction = true, addons = true, clock = true, character = true, spells = true, professions = true,
    options = true, invites = true, rolls = true, meter = true, notices = true, bars = true, zonemap = true, finder = true, achievements = true, calendar = true } }

local C = ns.Canvas
local Dress = ns.Dress

-- Opens again and again with more inside each time, so it is gone over every time
local function OnOpen(frame, fn)
    fn(frame)
    frame:HookScript("OnShow", fn)
end

-- The rows of a list: the game reuses them, so each one is dressed the first time it shows
local function Rows(list, dress)
    if not (list and list.ForEachFrame) then return function() end end
    local function All()
        if list:GetView() then list:ForEachFrame(dress) end
    end
    if list.Update then hooksecurefunc(list, "Update", All) end
    return All
end

-- Some titles have no name to reach them by, only their text
local function TitleWith(frame, text)
    for _, region in ipairs({ frame:GetRegions() }) do
        if text and region:GetObjectType() == "FontString" and region:GetText() == text then Dress.Title(region) end
    end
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
    local All = Rows(frame.ScrollBox, TrainerRow)
    OnOpen(frame, function()
        Dress.Window(frame, true)
        Dress.Fade(frame.BG)
        Dress.Fade(ClassTrainerFrameMoneyBg)
        for _, part in ipairs({ "Left", "Middle", "Right" }) do Dress.Fade(_G["ClassTrainerStatusBar" .. part]) end
        Dress.Button(frame.TrainButton, true)
        if frame.skillStepButton then TrainerRow(frame.skillStepButton) end
        Dress.Inside(frame)
        All()
    end)
end

local function Prompts()
    local split = StackSplitFrame
    if split and Dress.First(split) then
        Dress.Fade(split.SingleItemSplitBackground)
        Dress.Fade(split.MultiItemSplitBackground)
        Dress.Panel(split, split, 22, 0)
        local box = Dress.Box(split, 10)
        -- Around the number, between the two arrows
        box:ClearAllPoints()
        box:SetPoint("CENTER", split, "CENTER", 2, 18)
        box:SetSize(112, 24)
        Dress.Button(split.OkayButton, true)
        Dress.Button(split.CancelButton)
    end
    if ReadyCheckListenerFrame then
        OnOpen(ReadyCheckListenerFrame, function(frame)
            Dress.Window(frame)
            local holder = frame.PortraitContainer
            if holder then Dress.Ring(frame, holder.Portrait, holder:GetFrameLevel() - 1) end
            Dress.Button(frame.YesButton, true)
            Dress.Button(frame.NoButton)
        end)
    end
    for _, name in ipairs({ "RolePollPopup", "LFDRoleCheckPopup" }) do
        local popup = _G[name]
        if popup then
            OnOpen(popup, function(frame)
                Dress.Button(_G[name .. "AcceptButton"], true)
                Dress.Close(frame.CloseButton)
                Dress.Inside(frame)
            end)
        end
    end
    if GuildInviteFrame then
        OnOpen(GuildInviteFrame, function(frame)
            Dress.Border(frame, -6)
            Dress.Inside(frame)
        end)
    end
end

local function GuildRow(row)
    if not (row.Background and row.Selection) or not Dress.First(row) then return end
    Dress.Fade(row.Background)
    Dress.Box(row, 12, -1)
end

local function Guild()
    local frame = CommunitiesFrame
    if not frame then return end
    local list = frame.CommunitiesList
    local All = Rows(list and list.ScrollBox, GuildRow)
    OnOpen(frame, function()
        Dress.Window(frame)
        local overlay = frame.PortraitOverlay
        -- On the overlay, which goes away when the window is made small
        if overlay then Dress.Ring(overlay, overlay.Portrait, overlay:GetFrameLevel() - 1) end
        if list and Dress.First(list) then
            Dress.FadeTextures(list)
            if list.FilligreeOverlay then Dress.FadeTextures(list.FilligreeOverlay) end
            Dress.Box(list, 14, 2)
            -- Its own border would be a second one around the same list
            if list.InsetFrame and Dress.First(list.InsetFrame) then Dress.Fade(list.InsetFrame.NineSlice) end
        end
        Dress.Inside(frame)
        All()
    end)
    for _, name in ipairs({ "CommunitiesGuildLogFrame", "CommunitiesGuildTextEditFrame" }) do
        if _G[name] then
            OnOpen(_G[name], function(window)
                Dress.Border(window, -6)
                Dress.Inside(window)
            end)
        end
    end
    if CommunitiesSettingsDialog then
        OnOpen(CommunitiesSettingsDialog, function(window)
            Dress.Button(window.Accept, true)
            Dress.Inside(window)
        end)
    end
end

local function Inspect()
    if not InspectFrame then return end
    OnOpen(InspectFrame, function(frame)
        Dress.Window(frame, true)
        for _, side in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Left", "Right", "Top", "Bottom", "Bottom2" }) do
            Dress.Fade(_G["InspectModelFrameBorder" .. side])
        end
        Dress.Inside(frame)
    end)
end

local function IconPicker(popup)
    local box = popup.BorderBox
    Dress.Fade(popup.BG)
    Dress.Border(box, 0, popup)
    if box then Dress.Button(box.OkayButton, true) end
    Dress.Inside(popup)
end

local function Macros()
    local frame = MacroFrame
    if not frame then return end
    OnOpen(frame, function()
        Dress.Window(frame)
        Dress.Ring(frame, MacroFramePortrait, frame:GetFrameLevel())
        TitleWith(frame, CREATE_MACROS)
        -- The line across is two pieces of one picture, and only the first has a name
        local line = MacroHorizontalBarLeft
        local picture = line and line:GetTexture()
        for _, region in ipairs({ frame:GetRegions() }) do
            if picture and region:GetObjectType() == "Texture" and region:GetTexture() == picture then Dress.Fade(region) end
        end
        Dress.Button(MacroSaveButton, true)
        Dress.Inside(frame)
    end)
    if MacroPopupFrame then OnOpen(MacroPopupFrame, IconPicker) end
end

-- Half of the character window. The lists are drawn a level below it, so ours goes down there too
local function Half(host, level)
    if not host or not Dress.First(host) then return end
    Dress.FadeTextures(host)
    for _, child in ipairs({ host:GetChildren() }) do
        if not child:IsForbidden() then Dress.FadeTextures(child) end
    end
    Dress.Box(host, 14, -4):SetFrameLevel(level)
end

-- The addon has its own panel for the first tab, which hides this window with its alpha and scale:
-- what is added here goes with it. The gear slots are lent to that panel, so they are not touched
local function CharacterTabs()
    local frame = CharacterFrame
    if not frame then return end
    local lists = {}
    for _, name in ipairs({ "ReputationFrame", "SkillsFrame", "TokenFrame", "StatisticsFrame" }) do
        local pane = _G[name]
        if pane then lists[#lists + 1] = Rows(pane.ScrollBox, Dress.Fold) end
    end
    OnOpen(frame, function()
        Dress.Window(frame, true)
        Half(frame.LeftPaneHost, frame:GetFrameLevel())
        Half(frame.RightPaneHost, frame:GetFrameLevel())
        local doll = PaperDollFrame
        if doll then
            local strip = doll.TopBackgroundStripHost
            if strip then Dress.FadeTextures(strip) end
            for _, pane in ipairs({ doll.TitleManagerPane or false, doll.EquipmentManagerPane or false }) do
                if pane then Dress.Fade(pane.Border) end
            end
        end
        local stats = CharacterStatsPaneScrollBox
        if stats then
            Dress.Fade(stats.Border)
            Dress.Fade(stats.ClassBackground)
        end
        Dress.Inside(frame)
        for _, All in ipairs(lists) do All() end
    end)
    for _, window in ipairs({ CurrencyTransferLog or false, CurrencyTransferMenu or false }) do
        if window then
            OnOpen(window, function()
                Dress.Window(window)
                Dress.Fade(window.Background)
                Dress.Button(window.Content and window.Content.ConfirmButton, true)
                Dress.Inside(window)
            end)
        end
    end
    if GearManagerPopupFrame then OnOpen(GearManagerPopupFrame, IconPicker) end
end

local function DressingRoom()
    if not DressUpFrame then return end
    OnOpen(DressUpFrame, function(frame)
        Dress.Window(frame, true)
        for _, side in ipairs({ frame.SetSelectionPanel or false, frame.CustomSetDetailsPanel or false }) do
            if side and side.BlackBackground and Dress.First(side) then
                Dress.FadeAtlas(side, "dressingroom-sideframe")
                Dress.Panel(side, side.BlackBackground, 22, 5)
            end
        end
        Dress.Inside(frame)
    end)
end

local function Collections()
    if not CollectionsJournal then return end
    OnOpen(CollectionsJournal, function(frame)
        Dress.Window(frame, true)
        Dress.Inside(frame)
    end)
end

local function Auction()
    if not AuctionHouseFrame then return end
    OnOpen(AuctionHouseFrame, function(frame)
        Dress.Window(frame, true)
        for _, money in ipairs({ frame.MoneyFrameBorder or false, frame.MoneyFrame or false }) do
            if money then Dress.FadeTextures(money) end
        end
        local search = frame.SearchBar
        if search then
            Dress.Square(search.FavoritesSearchButton)
            Dress.Button(search.SearchButton, true)
        end
        for _, key in ipairs({ "ItemSellFrame", "CommoditiesSellFrame", "WoWTokenSellFrame" }) do
            if frame[key] then Dress.Button(frame[key].PostButton, true) end
        end
        if frame.BuyDialog then Dress.Button(frame.BuyDialog.BuyNowButton, true) end
        local function Refresh(holder, depth)
            for _, child in ipairs({ holder:GetChildren() }) do
                if not child:IsForbidden() then
                    if child.RefreshButton then Dress.Square(child.RefreshButton) end
                    if depth < 3 and not child.ScrollTarget then Refresh(child, depth + 1) end
                end
            end
        end
        Refresh(frame, 0)
        Dress.Inside(frame)
    end)
end

local function Addons()
    if AddonList then
        OnOpen(AddonList, function(frame)
            Dress.Window(frame)
            Dress.Button(frame.OkayButton, true)
            Dress.Inside(frame)
        end)
    end
    if AddonDialog then OnOpen(AddonDialog, function(frame) Dress.Inside(frame) end) end
end

local function Clock()
    if TimeManagerFrame then
        OnOpen(TimeManagerFrame, function(frame)
            Dress.Window(frame)
            Dress.Ring(frame, TimeManagerGlobe, frame:GetFrameLevel())
            TitleWith(frame, TIMEMANAGER_TITLE)
            Dress.Inside(frame)
        end)
    end
    if StopwatchFrame then
        OnOpen(StopwatchFrame, function(frame)
            Dress.Plain(frame, 14)
            Dress.Close(StopwatchCloseButton)
        end)
    end
end

-- The book's text is made for parchment. The game colours it once, when it makes each row, so ours stays
local inked = setmetatable({}, { __mode = "k" })
local function Ink(row)
    if inked[row] or row:IsForbidden() then return end
    inked[row] = true
    local text = row.TextContainer
    if text then
        for _, key in ipairs({ "Name", "SubName", "RequiredLevel" }) do
            if text[key] then text[key]:SetTextColor(0.92, 0.9, 0.86) end
        end
    elseif row.Text then
        Dress.Fade(row.Backplate)
        Dress.Title(row.Text)
    end
end

-- What drops down from a search box while typing
local function Preview(found)
    if not found or not Dress.First(found) then return end
    for _, key in ipairs({ "Background", "BorderAnchor", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "TopBorder" }) do
        Dress.Fade(found[key])
    end
    Dress.Box(found, 12, 2)
end

local function Book(book)
    local pages = book.PagedSpellsFrame
    if not pages then return end
    if Dress.First(book) then
        for _, key in ipairs({ "TopBar", "BookBGHalved", "BookBGLeft", "BookBGRight", "Bookmark", "BookCornerFlipbook" }) do
            Dress.Fade(book[key])
        end
        local box = Dress.Box(book, 14)
        box:ClearAllPoints()
        box:SetAllPoints(pages)
        local number = pages.PagingControls and pages.PagingControls.PageText
        if number then number:SetTextColor(0.92, 0.9, 0.86) end
        local function All()
            -- It stops going over them at the first one that answers something
            pages:ForEachFrame(function(row) Ink(row) end)
        end
        hooksecurefunc(pages, "DisplayViewsForCurrentPage", All)
        All()
    end
    Preview(book.SearchPreviewContainer)
end

local function Spells()
    if PlayerSpellsFrame then
        OnOpen(PlayerSpellsFrame, function(frame)
            Dress.Window(frame, true)
            if frame.SpellBookFrame then Book(frame.SpellBookFrame) end
            local talents = frame.TalentsFrame
            if talents then
                Dress.Button(talents.ApplyButton, true)
                local edge = talents.BackgroundBorder
                if edge and Dress.Picture(talents, edge) then Dress.Fade(edge) end
            end
            Dress.Inside(frame)
        end)
    end
    for _, name in ipairs({ "ClassTalentLoadoutCreateDialog", "ClassTalentLoadoutEditDialog", "ClassTalentLoadoutImportDialog" }) do
        if _G[name] then
            OnOpen(_G[name], function(dialog)
                Dress.Button(dialog.AcceptButton, true)
                Dress.Title(dialog.Title)
                Dress.Check(dialog.UsesSharedActionBars and dialog.UsesSharedActionBars.CheckButton)
                Dress.Inside(dialog)
            end)
        end
    end
    if HeroTalentsSelectionDialog then
        OnOpen(HeroTalentsSelectionDialog, function(dialog)
            Dress.Window(dialog)
            Dress.Inside(dialog)
        end)
    end
end

local function RankBar(bar)
    if not (bar and bar.Border and bar.Background) then return end
    -- Low as it is, the corners of a thicker border would run into each other
    if Dress.Picture(bar, bar.Background, nil, 10, 3) then Dress.Fade(bar.Border) end
end

-- The small windows inside: their background is one more picture, over the one every window has
local function Dialog(dialog, accept)
    if not dialog then return end
    Dress.Button(accept and dialog[accept], true)
    Dress.Window(dialog)
    Dress.FadeAtlas(dialog, "Professions-QualityWindow-Background")
end

local function RecipeList(list)
    if not list or not Dress.First(list) then return end
    Dress.Fade(list.Background)
    Dress.Fade(list.BackgroundNineSlice)
    Dress.Box(list, 14)
    Rows(list.ScrollBox, Dress.Fold)()
end

local function Professions()
    if ProfessionsFrame then
        OnOpen(ProfessionsFrame, function(frame)
            Dress.Window(frame, true)
            local page = frame.CraftingPage
            if page then
                Dress.FadeAtlas(page, "Profession-Background-Template2")
                RecipeList(page.RecipeList)
                Dress.Picture(page.SchematicForm, nil, "common-insideframe")
                RankBar(page.RankBar)
                Dress.Button(page.CreateButton, true)
                Dialog(page.SchematicForm and page.SchematicForm.QualityDialog, "AcceptButton")
            end
            local orders = frame.OrdersPage
            if orders then
                local browse, view = orders.BrowseFrame, orders.OrderView
                if browse then
                    RecipeList(browse.RecipeList)
                    Dress.Square(browse.FavoritesSearchButton)
                    Dress.Button(browse.SearchButton, true)
                end
                if view then
                    Dress.Picture(view.OrderDetails)
                    RankBar(view.RankBar)
                    for _, key in ipairs({ "CreateButton", "CompleteOrderButton", "StartRecraftButton" }) do Dress.Button(view[key], true) end
                    Dress.Button(view.OrderInfo and view.OrderInfo.StartOrderButton, true)
                    Dialog(view.DeclineOrderDialog, "ConfirmButton")
                end
            end
            Dress.Inside(frame)
        end)
    end
    if InspectRecipeFrame then
        OnOpen(InspectRecipeFrame, function(frame)
            Dress.Window(frame, true)
            Dress.Picture(frame.SchematicForm)
            Dress.Inside(frame)
        end)
    end
end

-- Two parchment pages with dark text, which stay: only the window around them changes
local function ProfessionsBook()
    if not ProfessionsBookFrame then return end
    OnOpen(ProfessionsBookFrame, function(frame)
        local inset = frame.Inset
        if inset and Dress.First(inset) then
            Dress.Fade(inset.Bg)
            Dress.Fade(inset.NineSlice)
        end
        Dress.Window(frame, true)
        Dress.Inside(frame)
    end)
end

local function Orders()
    if not ProfessionsCustomerOrdersFrame then return end
    OnOpen(ProfessionsCustomerOrdersFrame, function(frame)
        Dress.Window(frame, true)
        if frame.MoneyFrameBorder then Dress.FadeTextures(frame.MoneyFrameBorder) end
        local search = frame.BrowseOrders and frame.BrowseOrders.SearchBar
        if search then
            Dress.Square(search.FavoritesSearchButton)
            Dress.Button(search.SearchButton, true)
        end
        if frame.MyOrdersPage then Dress.Square(frame.MyOrdersPage.RefreshButton) end
        local form = frame.Form
        if form then
            Dress.Button(form.PaymentContainer and form.PaymentContainer.ListOrderButton, true)
            Dialog(form.QualityDialog, "AcceptButton")
            -- The close button of this one is a wide one with text, not a cross
            local listings = form.CurrentListings
            if listings then
                Dress.Button(listings.CloseButton)
                Dress.Window(listings)
            end
        end
        Dress.Inside(frame)
    end)
end

local function FadeNamed(prefix, names)
    for _, name in ipairs(names) do Dress.Fade(_G[prefix .. name]) end
end

-- Retail's
local function Finder()
    if PVEFrame then
        OnOpen(PVEFrame, function(frame)
            Dress.Window(frame, true)
            FadeNamed("PVEFrame", { "BlueBg", "TLCorner", "TRCorner", "BRCorner", "BLCorner", "LLVert", "RLVert", "BottomLine", "TopLine", "TopFiligree", "BottomFiligree" })
            if frame.shadows then Dress.FadeTextures(frame.shadows) end
            FadeNamed("LFDParentFrame", { "RoleBackground", "TopTileStreaks" })
            Dress.Fade(_G.RaidFinderFrameRoleBackground)
            for _, name in ipairs({ "LFDQueueFrameFindGroupButton", "RaidFinderFrameFindRaidButton", "ScenarioQueueFrameFindGroupButton" }) do
                Dress.Button(_G[name], true)
            end
            local list = LFGListFrame
            if list then
                for _, path in ipairs({ { "CategorySelection", "FindGroupButton" }, { "SearchPanel", "SignUpButton" }, { "EntryCreation", "ListGroupButton" } }) do
                    Dress.Button(list[path[1]] and list[path[1]][path[2]], true)
                end
                for _, key in ipairs({ "SearchPanel", "ApplicationViewer" }) do
                    if list[key] then Dress.Square(list[key].RefreshButton) end
                end
            end
            Dress.Inside(frame)
        end)
    end
    for name, accept in pairs({ LFGListApplicationDialog = "SignUpButton", LFGListInviteDialog = "AcceptButton" }) do
        if _G[name] then
            OnOpen(_G[name], function(dialog)
                Dress.Button(dialog[accept], true)
                Dress.Inside(dialog)
            end)
        end
    end
end

local function FinderRow(row)
    if row.CollapseIcon then
        Dress.Row(row, row.ResultBG, row.Highlight)
    elseif row.InviteButton then
        Dress.Row(row, row.Background)
        Dress.Square(row.InviteButton)
    end
end

-- Forever's: three windows one over the other, in a frame with only the eye and the tabs
local function FinderClassic()
    local parent, list, browse, who = LFGParentFrame, LFGListingFrame, LFGBrowseFrame, LFGWhoListFrame
    if not parent then return end
    local groups, people = Rows(browse and browse.ScrollBox, FinderRow), Rows(who and who.ScrollBox, FinderRow)
    -- Before the window, which would take it for one like the others
    local function Inner(inset)
        if not inset or not Dress.First(inset) then return end
        Dress.Fade(inset.CustomBG)
        Dress.Fade(inset.Border)
        Dress.Box(inset, 14)
    end
    OnOpen(parent, function()
        if list then
            Inner(list.Inset)
            Dress.Window(list)
            if list.RolesSection then Dress.FadeTextures(list.RolesSection) end
            Dress.Fade(list.DividerFrame and list.DividerFrame.Divider)
            Dress.Button(list.PostButton, true)
            local roles = list.SoloRoleButtons or {}
            for _, holder in ipairs({ roles.Tank or false, roles.Healer or false, roles.DPS or false, list.NewPlayerFriendlyButton or false }) do
                if holder then Dress.Check(holder.CheckButton) end
            end
        end
        if browse then
            Inner(browse.Inset)
            Dress.Window(browse)
            Dress.Fade(browse.BackgroundArt)
            Dress.Square(browse.RefreshButton)
            Dress.Button(browse.GroupInviteButton, true)
        end
        if who then
            Dress.Window(who)
            if who.BackgroundArt and Dress.First(who.BackgroundArt) then
                for _, key in ipairs({ "BackgroundArt", "headerBackground", "insideFrame" }) do Dress.Fade(who[key]) end
                local box = Dress.Box(who, 14)
                box:ClearAllPoints()
                box:SetAllPoints(who.BackgroundArt)
            end
            Dress.Square(who.WhoSearch)
        end
        -- Over the three, which draw their borders above the frame that holds them
        Dress.Ring(parent, _G.LFGParentFramePortrait, parent:GetFrameLevel() + 500)
        Dress.Inside(parent)
        groups()
        people()
    end)
end

local function AchievementRow(row)
    if row.Button and row.Button.Background and Dress.First(row) then Dress.Row(row.Button, row.Button.Background) end
end

-- The cards keep their parchment: their text is black. The chosen category is told by its light, which stays too
local function Achievements()
    local frame = AchievementFrame
    if not frame then return end
    local list = frame.Categories
    local All = Rows(list and list.ScrollBox, AchievementRow)
    OnOpen(frame, function()
        Dress.Border(frame)
        Dress.Fade(frame.Background)
        local sides = { "CategoriesBG", "WaterMark" }
        for _, side in ipairs({ "Left", "Right", "Top", "Bottom", "TopLeft", "TopRight", "BottomLeft", "BottomRight" }) do
            sides[#sides + 1] = "MetalBorder" .. side
            sides[#sides + 1] = "WoodBorder" .. side
        end
        FadeNamed("AchievementFrame", sides)
        for _, name in ipairs({ "AchievementFrameAchievements", "AchievementFrameSummary" }) do Dress.Fade(_G[name] and _G[name].Background) end
        local header = frame.Header
        if header and header.PointBorder and Dress.First(header) then
            for _, key in ipairs({ "Left", "Right", "PointBorder", "RightDDLInset" }) do Dress.Fade(header[key]) end
            Dress.Panel(header, header.PointBorder, 22, 14)
        end
        Preview(frame.SearchPreviewContainer)
        local results = frame.SearchResults
        if results and Dress.First(results) then
            Dress.FadeTextures(results)
            Dress.Panel(results, results, 26, 0)
        end
        Dress.Close(_G.AchievementFrameCloseButton)
        Dress.Inside(frame)
        All()
    end)
end

-- What Forever has in place of the achievements
local function Legacy()
    local frame = LegacySystemFrame
    if not frame then return end
    local page, tree = frame.ChallengesPage, frame.TreePage
    local list = page and page.CategoryList
    local All = Rows(list and list.ScrollBox, Dress.Choice)
    OnOpen(frame, function()
        Dress.Window(frame, true)
        if page and Dress.First(page) then
            Dress.Fade(page.Background)
            if page.VerticalDivider then Dress.FadeTextures(page.VerticalDivider) end
            if list then Dress.Box(list, 14) end
            if page.DetailPane then Dress.Box(page.DetailPane, 14) end
        end
        Dress.Rim(frame.RewardTrackPage, frame)
        Dress.Rim(tree, frame)
        local panel = tree and tree.LegacyTreeTraitPanel
        if panel then
            Dress.Button(panel.ApplyButton, true)
            Preview(panel.SearchPreviewContainer)
        end
        Dress.Inside(frame)
        All()
    end)
end

local function Calendar()
    local frame = CalendarFrame
    if not frame then return end
    OnOpen(frame, function()
        if Dress.First(frame) then
            for _, part in ipairs({ "TopLeft", "TopMiddle", "TopRight", "LeftTop", "LeftMiddle", "LeftBottom", "RightTop", "RightMiddle", "RightBottom", "BottomLeft", "BottomMiddle", "BottomRight" }) do
                Dress.Fade(_G["CalendarFrame" .. part .. "Texture"])
            end
            for i = 1, 7 do Dress.Fade(_G["CalendarWeekday" .. i .. "Background"]) end
            FadeNamed("Calendar", { "MonthBackground", "YearBackground" })
            Dress.Title(_G.CalendarMonthName)
            Dress.Panel(frame, frame, 28, 5)
        end
        -- What a day shows (its events, today, the days of other months) is drawn over this
        for i = 1, 42 do
            local day = _G["CalendarDayButton" .. i]
            if day then Dress.Row(day, day:GetNormalTexture()) end
        end
        for _, name in ipairs({ "CreateEventCreate", "ViewEventAccept", "MassInviteAccept", "TexturePickerAccept" }) do
            Dress.Button(_G["Calendar" .. name .. "Button"], true)
        end
        FadeNamed("Calendar", { "CreateEventFrameButtonBackground", "EventPickerFrameButtonBackground", "TexturePickerFrameButtonBackground",
            "CreateEventMassInviteButtonBorder", "CreateEventRaidInviteButtonBorder", "CreateEventCreateButtonBorder",
            "EventPickerCloseButtonBorder", "TexturePickerCancelButtonBorder", "TexturePickerAcceptButtonBorder" })
        Dress.Inside(frame)
    end)
end

local function OptionCategory(row)
    if row.Toggle then
        Dress.Lit(row, row.Texture, "Options_List_Active", "UpdateStateInternal")
    else
        Dress.Row(row, row.Background)
    end
end

local function OptionRow(row)
    if not Dress.First(row) then return end
    local function Go()
        Dress.Section(row)
        Dress.Inside(row)
    end
    -- The quality of the graphics: a frame with two tabs on its edge, which stay over it
    if row.BaseTab and row.NineSlice then
        local box = Dress.Plain(row.NineSlice, 14)
        if box then box:SetFrameLevel(row:GetFrameLevel()) end
    end
    -- The keys of a section come and go each time the row is lent to another
    if row.bindingsPool and row.Init then hooksecurefunc(row, "Init", Go) end
    Go()
end

-- The pages other addons add are theirs, so nothing goes over the whole window
local function GameOptions()
    local frame = SettingsPanel
    if frame then
        local side, main = frame.CategoryList, frame.Container
        local list = main and main.SettingsList
        local Categories, Options = Rows(side and side.ScrollBox, OptionCategory), Rows(list and list.ScrollBox, OptionRow)
        OnOpen(frame, function()
            if Dress.First(frame) then
                -- The title is one more piece of the border
                if frame.NineSlice then
                    Dress.FadeTextures(frame.NineSlice)
                    Dress.Title(frame.NineSlice.Text)
                end
                Dress.Fade(frame.Bg)
                Dress.FadeAtlas(frame, "Options_InnerFrame")
                Dress.Panel(frame, frame, 28, 5)
                if side then Dress.Box(side, 14, 6) end
                if main then Dress.Box(main, 14, 6) end
            end
            Dress.Close(frame.ClosePanelButton)
            Dress.Tab(frame.GameTab)
            Dress.Tab(frame.AddOnsTab)
            Dress.Button(frame.ApplyButton, true)
            Dress.Button(frame.CloseButton)
            Dress.Edit(frame.SearchBox)
            if side then Dress.Inside(side) end
            if list then Dress.Inside(list) end
            Categories()
            Options()
        end)
    end
    if QuickKeybindFrame then
        OnOpen(QuickKeybindFrame, function(dialog)
            Dress.Button(dialog.OkayButton, true)
            Dress.Inside(dialog)
        end)
    end
end

-- Your group or your battle is ready. The picture of the place stays
local function Invites()
    for _, name in ipairs({ "LFGDungeonReadyDialog", "LFGDungeonReadyStatus", "PVPReadyDialog" }) do
        if _G[name] then
            OnOpen(_G[name], function(dialog)
                Dress.Border(dialog.Border, 0, dialog)
                Dress.Shrink(_G[name .. "CloseButton"])
                Dress.Button(dialog.enterButton, true)
                Dress.Fade(dialog.bottomArt)
                Dress.Inside(dialog)
            end)
        end
    end
    Dress.Note(QueueStatusFrame)
end

local function RollRow(row)
    local art = row.BackgroundArtFrame
    if not art or not Dress.First(art) then return end
    Dress.Fade(art.NameFrame)
    Dress.Fade(art.BorderFrame)
    Dress.Box(art, 12)
end

local function Rolls()
    local frame = GroupLootHistoryFrame
    if not frame then return end
    local All = Rows(frame.ScrollBox, RollRow)
    OnOpen(frame, function()
        Dress.Window(frame)
        Dress.Close(frame.ClosePanelButton)
        local timer = frame.Timer
        if timer and Dress.First(timer) then
            Dress.Fade(timer.Background)
            Dress.Fade(timer.Border)
            Dress.Box(timer, 8, 2)
        end
        -- The one that shines with a perfect roll lies over the row that got it
        if frame.PerfectAnimFrame then RollRow(frame.PerfectAnimFrame) end
        Dress.Inside(frame)
        All()
    end)
end

-- The bars keep their colours, their size and the opacity chosen for them
local function Meter()
    local function Window(window)
        if not Dress.First(window) then return end
        local body = window.MinimizeContainer
        if window.Header then
            Dress.Fade(window.Header)
            local bar = Dress.Box(window, 12)
            bar:ClearAllPoints()
            bar:SetAllPoints(window.Header)
        end
        -- Inside what folds, so it folds with it
        if body and body.Background then
            local box = Dress.Box(body, 12)
            if window.Header then
                box:ClearAllPoints()
                box:SetPoint("TOPLEFT", window.Header, "BOTTOMLEFT", 0, 0)
                box:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
            end
            Dress.Follow(window, "UpdateBackground", { body.Background }, box)
            Dress.Scroll(body.ScrollBar)
            local source = body.SourceWindow
            if source and Dress.First(source) then
                Dress.Fade(source.Background)
                Dress.Box(source, 14)
                Dress.Scroll(source.ScrollBar)
                Dress.Close(source.CloseButton)
            end
        end
        Dress.Step(window.SessionDropdown, 8)
    end
    local function All()
        for i = 1, 5 do
            local window = _G["DamageMeterSessionWindow" .. i]
            if window then Window(window) end
        end
    end
    if DamageMeter and DamageMeter.SetupSessionWindow then hooksecurefunc(DamageMeter, "SetupSessionWindow", All) end
    All()
end

local function Notices()
    if HelpTip and HelpTip.Show and HelpTip.framePool then
        local function Tips()
            for tip in HelpTip.framePool:EnumerateActive() do Dress.Tip(tip) end
        end
        hooksecurefunc(HelpTip, "Show", Tips)
        Tips()
    end
    Dress.Toast(BNToastFrame)
    Dress.Toast(TimeAlertFrame)
    if GhostFrame and Dress.Plain(GhostFrame, 14) then Dress.Glow(GhostFrame) end
end

local function Bars()
    for _, name in ipairs({ "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame" }) do
        local bar = _G[name]
        if bar and bar.Background and Dress.First(bar) then
            Dress.Follow(bar, "ApplyRangePresentation", { bar.Background, bar.Border }, Dress.Box(bar, 8, 1))
        end
    end
    -- The countdown to a battle or a pull: the game makes one bar for each, when it needs it
    local function Countdown()
        for i = 1, 5 do
            local name = "TimerTrackerTimer" .. i
            local bar = _G[name .. "StatusBar"]
            if bar and Dress.First(bar) then
                Dress.Fade(_G[name .. "StatusBarBorder"])
                Dress.Box(bar, 8, 3)
            end
        end
    end
    if TimerTracker_StartTimerOfType then hooksecurefunc("TimerTracker_StartTimerOfType", Countdown) end
    Countdown()
end

local function ZoneMap()
    local border = BattlefieldMapFrame and BattlefieldMapFrame.BorderFrame
    if border and Dress.First(border) then
        for _, key in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Top", "Bottom", "Left", "Right" }) do Dress.Fade(border[key]) end
        Dress.Fade(border.CloseButtonBorder)
        Dress.Box(border, 14, 3, true)
        Dress.Close(border.CloseButton)
    end
    Dress.Low(BattlefieldMapTab)
end

-- Key, name, description, and then what dresses it and the part of the game to wait for. A group can have more than one
M.GROUPS = {
    { "popups", "Confirmation messages", "Delete, leave the group, accept a summon...", Popups },
    { "menus", "Menus", "Right-click menus and drop-down lists", Menus },
    { "friends", "Friends", "Friends, raid and quick join", Friends },
    { "trade", "Trade", "Trading with another player", Trade },
    { "trainer", "Trainers", "Class and profession trainers", Trainer, "Blizzard_TrainerUI" },
    { "character", "Character tabs", "Reputation, skills, PvP, currency and statistics", CharacterTabs },
    { "prompts", "Small messages", "Splitting a stack, ready check, role check and guild invitations", Prompts },
    { "guild", "Guild and communities", "Chat, members, news and settings", Guild, "Blizzard_Communities" },
    { "inspect", "Inspect", "Another player's gear, PvP and guild", Inspect, "Blizzard_InspectUI" },
    { "macros", "Macros", "Macros and choosing their icon", Macros, "Blizzard_MacroUI" },
    { "dressup", "Dressing room", "Trying items on", DressingRoom },
    { "collections", "Collections", "Mounts, pets, toys, heirlooms and appearances", Collections, "Blizzard_Collections" },
    { "auction", "Auction house", "Buying, selling and your auctions", Auction, "Blizzard_AuctionHouseUI" },
    { "addons", "Addon list", "The list opened from the game menu", Addons },
    { "options", "Game options", "The game's own options and its quick keybinding", GameOptions },
    { "invites", "Group and battle ready", "The notice that your group or battleground is ready, and the wait in the queue", Invites },
    { "rolls", "Loot rolls list", "Who rolled what", Rolls },
    { "meter", "Damage meter", "The game's own damage meter", Meter },
    { "notices", "Tips and notices", "The game's tips, friends coming online and returning to the graveyard", Notices },
    { "bars", "Timers on screen", "Weapon swings and countdowns", Bars },
    { "zonemap", "Zone map", "The small map of the zone", ZoneMap, "Blizzard_BattlefieldMap" },
    { "spells", "Spellbook and talents", "The spellbook, the talents and their saved builds", Spells, "Blizzard_PlayerSpells" },
    { "professions", "Professions", "Recipes, crafting orders and the professions book", Professions, "Blizzard_Professions",
        ProfessionsBook, "Blizzard_ProfessionsBook", Orders, "Blizzard_ProfessionsCustomerOrders" },
    { "finder", "Group finder", "Looking for a group, groups on offer and who is online", Finder, false, FinderClassic, "Blizzard_GroupFinder_VanillaStyle" },
    { "achievements", "Achievements and Legacy", "Achievements, or Legacy in WoW Forever", Achievements, "Blizzard_AchievementUI", Legacy, "Blizzard_LegacySystem" },
    { "calendar", "Calendar", "The month, its events and creating one", Calendar, "Blizzard_Calendar" },
    { "clock", "Clock", "Alarm, clock settings and stopwatch", Clock, "Blizzard_TimeManager" },
}

M.OnEnable = function(self)
    local waiting = {}
    for _, group in ipairs(M.GROUPS) do
        for i = 4, self.db.profile[group[1]] ~= false and #group or 0, 2 do
            local fn, addon = group[i], group[i + 1]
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
