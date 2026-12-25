-- Run "luacheck ." from the root of the repository.
-- A new game function has to be added to read_globals below: that is what catches a misspelled name.
std = "lua51"
max_line_length = false
exclude_files = { "Libs/" }

ignore = {
    "212", -- unused argument
    "311", -- value overwritten before use
    "4..", -- shadowed or redefined local
    "542", -- empty if branch
}

-- Adapted from Glass, kept close to the original
files["Components/Chat/Glass"] = { ignore = { "211" } }
files["Components/Chat/Glass/Modules/VersionCheck.lua"] = { ignore = { "511" } }

-- The tests stand in for the game, so they set its functions
files["tests"] = { ignore = { "1.." } }

-- What the addon sets or changes
globals = {
    "BINDING_HEADER_GONKASTUI", "BINDING_NAME_GONKASTUI_OPTIONS", "BINDING_NAME_GONKASTUI_PEEK",
    "BINDING_NAME_GONKASTUI_RADIAL", "GonkastUI_Peek", "GonkastUI_Radial", "GonkastUI_ToggleOptions",
    "BNToastFrame", "MerchantFrame", "StaticPopupDialogs",
}

-- The game's API
read_globals = {
    -- Windows the addon dresses
    "AddFriendEntryFrameAcceptButton", "AddFriendEntryFrameCancelButton", "AddFriendFrame", "BattleNetInviteFrame", "ClassTrainerFrame", "ClassTrainerFrameMoneyBg",
    "FriendsFrame", "FriendsFrameBattlenetFrame", "FriendsFrameIcon", "FriendsFrameTitleText", "TradeFrame", "TradeFrameTradeButton",
    "CharacterFrame", "CharacterStatsPaneScrollBox", "CurrencyTransferLog", "CurrencyTransferMenu", "GearManagerPopupFrame", "PaperDollFrame",
    "AddonDialog", "AddonList", "AuctionHouseFrame", "CREATE_MACROS", "CollectionsJournal", "CommunitiesFrame", "CommunitiesSettingsDialog", "DressUpFrame",
    "GuildInviteFrame", "InspectFrame", "MacroFrame", "MacroFramePortrait", "MacroHorizontalBarLeft", "MacroPopupFrame", "MacroSaveButton",
    "BNToastFrame", "BattlefieldMapFrame", "BattlefieldMapTab", "DamageMeter", "GhostFrame", "GroupLootHistoryFrame", "HelpTip", "QueueStatusFrame", "TimeAlertFrame", "TimerTracker_StartTimerOfType",
    "AchievementFrame", "CalendarFrame", "LFGBrowseFrame", "LFGListFrame", "LFGListingFrame", "LFGParentFrame", "LFGWhoListFrame", "LegacySystemFrame", "PVEFrame", "QuickKeybindFrame", "SettingsPanel",
    "HeroTalentsSelectionDialog", "InspectRecipeFrame", "PlayerSpellsFrame", "ProfessionsBookFrame", "ProfessionsCustomerOrdersFrame", "ProfessionsFrame",
    "ReadyCheckListenerFrame", "StopwatchCloseButton", "StopwatchFrame", "TIMEMANAGER_TITLE", "TimeManagerFrame", "TimeManagerGlobe",
    "ACCEPT", "ADDONS", "ATTACHMENTS_MAX_RECEIVE", "ATTACHMENTS_MAX_SEND", "AbbreviateLargeNumbers",
    "AbbreviateNumbers", "Ambiguate", "AnchorUtil", "ArenaUtil", "AuraContainerItemEnchantmentSlot",
    "AuraContainerSortDirection", "AuraContainerSortMethod", "AuraUtil", "AutoCastOverlayManagerMixin",
    "AutoCastShine_AutoCastStart", "AutoCastShine_AutoCastStop", "AutoLootMailItem", "BINDING_NAME_DISMOUNT",
    "BNGetNumFriends", "BUFF_MAX_DISPLAY", "BankFrame", "BattlePetToolTip_ShowLink",
    "BattlePetTooltip", "BreakUpLargeNumbers", "BuyMerchantItem", "BuybackItem", "CALENDAR", "CANCEL",
    "CHARACTER_BUTTON", "CRAFTING_ORDER_MAIL_CANCELED_BODY", "CRAFTING_ORDER_MAIL_EXPIRED_BODY", "C_ActionBar",
    "C_AddOnProfiler", "C_AddOns", "C_Bank", "C_BattleNet", "C_CVar", "C_CampaignInfo", "C_ChallengeMode",
    "C_ChatBubbles", "C_ChatInfo", "C_ClassColor", "C_Console", "C_Container", "C_CurrencyInfo",
    "C_EquipmentSet", "C_FriendList", "C_GamePad", "C_GameRules", "C_GossipInfo", "C_IncomingSummon", "C_Item",
    "C_Loot", "C_Mail", "C_MajorFactions", "C_Map", "C_MerchantFrame", "C_Minimap", "C_MountJournal",
    "C_NamePlate", "C_NamePlateManager", "C_NewItems", "C_PaperDollInfo", "C_PartyInfo", "C_PlayerInfo",
    "C_PlayerInteractionManager", "C_PvP", "C_QuestInfoSystem", "C_QuestLog", "C_Reputation", "C_Scenario",
    "C_ScenarioInfo", "C_ScriptErrors", "C_SpecializationInfo", "C_Spell", "C_StringUtil", "C_SuperTrack",
    "C_TalkingHead", "C_TaskQuest", "C_Texture", "C_Timer", "C_TooltipInfo", "C_UIWidgetManager", "C_UnitAuras",
    "C_XMLUtil", "CameraZoomIn", "CameraZoomOut", "CanAffordMerchantItem", "CanComplainInboxItem",
    "CanDualWield", "CanGuildBankRepair", "CanMerchantRepair", "ChangeActionBarPage", "CharacterFrame",
    "ChatAlertFrame", "ChatFrameUtil", "ChatTypeInfo", "ClearCursor", "ClearOverrideBindings",
    "ClickSendMailItemButton", "CloseLoot", "CloseMail", "CloseMerchant", "CollapseQuestHeader",
    "CompactArenaFrame", "ConsoleGetAllCommands", "CooldownFrame_Set", "CreateAndInitFromMixin", "CreateColor",
    "CreateFont", "CreateFontFamily", "CreateFrame", "CreateFromMixins", "CreateObjectPool",
    "CreateUnitHealPredictionCalculator", "CursorHasItem", "CurveConstants", "DEAD", "DEBUFF_MAX_DISPLAY",
    "DEFAULT_CHAT_FRAME", "DELETE", "DeleteInboxItem", "Dismount", "DoEmote", "DoReadyCheck", "END_REFUND",
    "ERR_NOT_IN_COMBAT", "EXIT_GAME", "EditModeMagnetismManager", "EditModeManagerFrame", "Enum",
    "EquipmentManager_EquipSet", "ExpandQuestHeader", "FACTION_ALLIANCE", "FACTION_BAR_COLORS", "FACTION_HORDE",
    "FCFDock_GetSelectedWindow", "FCF_OpenNewWindow", "FCF_RestorePositionAndDimensions", "FCF_StopAlertFlash",
    "GAMEMENU_OPTIONS", "GENERAL_CHAT_DOCK", "GameEvent", "GameFontHighlightLarge", "GameFontNormal",
    "GameFontNormalLarge", "GameLimitedMode_IsActive", "GameTime_GetFormattedTime", "GameTooltip",
    "GameTooltip_Hide", "GameTooltip_SetDefaultAnchor", "GameTooltip_ShowCompareItem", "GeneralDockManager",
    "GetActionBarPage", "GetActionTexture", "GetAddOnInfo", "GetAddOnMemoryUsage", "GetAddOnMetadata",
    "GetAutoCompleteRealms", "GetAverageItemLevel", "GetBindingAction", "GetBindingKey", "GetBindingText",
    "GetBuildInfo", "GetBuybackItemInfo", "GetBuybackItemLink", "GetCVar", "GetCVarBool", "GetCameraZoom",
    "GetChatWindowInfo", "GetCreatureDifficultyColor", "GetCurrentBindingSet", "GetCurrentTitle",
    "GetCursorInfo", "GetCursorPosition", "GetDetailedItemLevelInfo", "GetDifficultyColor", "GetFramerate",
    "GetGuildRosterInfo", "GetInboxHeaderInfo", "GetInboxInvoiceInfo", "GetInboxItem", "GetInboxItemLink",
    "GetInboxNumItems", "GetInboxText", "GetInstanceInfo", "GetInventoryItemCooldown", "GetInventoryItemCount",
    "GetInventoryItemDurability", "GetInventoryItemID", "GetInventoryItemLink", "GetInventoryItemQuality",
    "GetInventoryItemTexture", "GetInventorySlotInfo", "GetItemInfo", "GetItemInfoInstant", "GetItemStats",
    "GetLFGQueueStats", "GetLatestThreeSenders", "GetLocale", "GetLootRollItemInfo", "GetLootRollItemLink",
    "GetLootRollTimeLeft", "GetLootSlotInfo", "GetLootSlotLink", "GetLootSlotType", "GetMerchantItemCostItem",
    "GetMerchantItemLink", "GetMerchantItemMaxStack", "GetMerchantNumItems", "GetMinimapZoneText",
    "GetMirrorTimerInfo", "GetMirrorTimerProgress", "GetMoney", "GetMoneyString", "GetMouseFoci",
    "GetMouseFocus", "GetNetStats", "GetNumAddOns", "GetNumArenaOpponentSpecs", "GetNumArenaOpponents",
    "GetNumBuybackItems", "GetNumGroupMembers", "GetNumGuildMembers", "GetNumLootItems", "GetNumQuestLogChoices",
    "GetNumQuestLogRewards", "GetNumShapeshiftForms", "GetNumSpecializations", "GetNumTitles",
    "GetPetActionCooldown", "GetPetActionInfo", "GetPetActionsUsable", "GetPhysicalScreenSize",
    "GetPlayerFacing", "GetPlayerInfoByGUID", "GetQuestDifficultyColor", "GetQuestLogChoiceInfo",
    "GetQuestLogCompletionText", "GetQuestLogItemLink", "GetQuestLogQuestText", "GetQuestLogRewardInfo",
    "GetQuestLogRewardMoney", "GetQuestLogRewardXP", "GetQuestLogSpecialItemCooldown",
    "GetQuestLogSpecialItemInfo", "GetQuestProgressBarPercent", "GetQuestUiMapID", "GetRaidRosterInfo",
    "GetRaidTargetIndex", "GetReadyCheckStatus", "GetRealZoneText", "GetRealmName", "GetRepairAllCost",
    "GetScreenWidth", "GetSendMailItem", "GetSendMailItemLink", "GetSendMailPrice", "GetShapeshiftFormCooldown",
    "GetShapeshiftFormID", "GetShapeshiftFormInfo", "GetSpecialization", "GetSpecializationInfo",
    "GetSpecializationRole", "GetSpecializationRoleEnum", "GetTaskInfo", "GetTasksTable", "GetTime",
    "GetTitleName", "GetWatchedFactionInfo", "GetWorldElapsedTime", "GetWorldElapsedTimers", "GetXPExhaustion",
    "GetZoneText", "HAVE_MAIL", "HAVE_MAIL_FROM", "HONOR", "HUD_EDIT_MODE_MENU", "HandleModifiedItemClick",
    "HasInboxItem", "HasNewMail", "HasOverrideActionBar", "HasSendMailItem", "HideRepairCursor", "HideUIPanel",
    "INTERRUPTED", "ITEM_QUALITY_COLORS", "ITEM_SPELL_KNOWN", "IconDataProviderExtraType",
    "IconDataProviderIconType", "IconDataProviderMixin", "InCombatLockdown", "InRepairMode",
    "InboxItemCanDelete", "InitiateRolePoll", "InputUtil", "IsAddOnLoaded", "IsAltKeyDown", "IsControlKeyDown",
    "IsFishingLoot", "IsFlying", "IsInGroup", "IsInGuild", "IsInInstance", "IsInRaid", "IsKeyDown",
    "IsModifiedClick", "IsModifierKeyDown", "IsMounted", "IsMouseButtonDown", "IsMouselooking",
    "IsPlayerAtEffectiveMaxLevel", "IsPlayerMoving", "IsPossessBarVisible", "IsQuestLogSpecialItemInRange",
    "IsResting", "IsShiftKeyDown", "IsTitleKnown", "IsWatchingHonorAsXP", "IsXPUserDisabled", "ItemLocation",
    "KEYRING_CONTAINER", "KeyRingButtonIDToInvSlotID", "LEAVE_VEHICLE", "LEVEL", "LE_LOOT_FILTER_ALL",
    "LE_LOOT_FILTER_BOE", "LE_LOOT_FILTER_CLASS", "LE_LOOT_FILTER_SPEC1", "LE_PARTY_CATEGORY_INSTANCE",
    "LE_SCENARIO_TYPE_CHALLENGE_MODE", "LibStub", "LootSlot", "LootSlotHasItem", "MAIL_REPLY_PREFIX",
    "MAINMENU_BUTTON", "MAX_COD_AMOUNT", "MAX_ITEM_COST", "MAX_PLAYER_LEVEL_TEXT", "MICRO_BUTTONS",
    "MIRRORTIMER_NUMTIMERS", "MailFrame", "MainMenuMicroButton_ShowAlert", "MenuUtil",
    "MerchantFrame_ConfirmExtendedItemCost", "MerchantFrame_ConfirmHighCostItem", "Minimap", "MinimapCluster",
    "MinimapConstants", "MinimapUtil", "Mixin", "MouselookStop", "NO", "NUM_BAG_SLOTS", "NUM_CHAT_WINDOWS",
    "NUM_CONTAINER_FRAMES", "NUM_LE_LFG_CATEGORYS", "NUM_TOTAL_EQUIPPED_BAG_SLOTS", "NamePlateUnitFrameMixin",
    "OKAY", "OpenMailFrame", "OpenWorldMap", "PAPERDOLL_STATCATEGORIES", "PAPERDOLL_STATINFO", "PLAYER",
    "PLAYER_OFFLINE", "PVP", "PaperDollFrame", "PickupBagFromSlot", "PickupInventoryItem", "PickupMerchantItem",
    "PickupPetAction", "PixelUtil", "PlaySound", "PowerBarColor", "PutItemInBag", "QUEST_WATCH_QUEST_READY",
    "QuestMapFrame_OpenToQuestDetails", "QuestMapQuestOptions_AbandonQuest", "QuestMapQuestOptions_ShareQuest",
    "QuestMapQuestOptions_TrackQuest", "RAID_CLASS_COLORS", "REPUTATION", "RETRIEVING_ITEM_INFO",
    "RegionalUniqueNamesEnabled", "RegisterAttributeDriver", "RegisterStateDriver", "RegisterUnitWatch",
    "RepairAllItems", "ReportFrame", "ReportInfo", "ResetCursor", "ReturnInboxItem", "RollOnLoot",
    "SCENARIO_FLAG_SUPRESS_STAGE_TEXT", "SOUNDKIT", "STANDARD_TEXT_FONT", "SaveBindings", "SecureCmdOptionParse",
    "SecureHandlerWrapScript", "SendMail", "SendMailFrame_EnableSendMailButton", "SetBinding", "SetCVar",
    "SetCurrentTitle", "SetMerchantFilter", "SetOverrideBinding", "SetOverrideBindingClick",
    "SetPortraitTexture", "SetRaidTargetIconTexture", "SetSendMailCOD", "SetSendMailMoney", "SetSendMailShowing",
    "SharedTooltip_SetBackdropStyle", "ShowRepairCursor", "ShowUIPanel", "SortBags", "SpellIsTargeting",
    "StackSplitFrame", "StaticPopup_Hide", "StaticPopup_Show", "StopSound", "SystemFont_NamePlate",
    "TAXI_CANCEL", "TAXI_CANCEL_DESCRIPTION", "TRACKING", "TUTORIAL_TITLE26", "TakeInboxItem", "TakeInboxMoney",
    "TakeInboxTextItem", "TaxiRequestEarlyLanding", "TextureLoadingGroupMixin", "ToggleCalendar",
    "ToggleCharacter", "ToggleQuestLog", "UIErrorsFrame", "UIParent", "UNKNOWN", "UNLOCK_WINDOW",
    "UnitAffectingCombat", "UnitCanAttack", "UnitCastingDuration", "UnitCastingInfo", "UnitChannelDuration",
    "UnitChannelInfo", "UnitClass", "UnitClassification", "UnitCreatureType", "UnitExists", "UnitFactionGroup",
    "UnitFrameUtil", "UnitGUID", "UnitGetDetailedHealPrediction", "UnitGroupRolesAssigned",
    "UnitHasIncomingResurrection", "UnitHealth", "UnitHealthMax", "UnitHealthPercent", "UnitHonor",
    "UnitHonorLevel", "UnitHonorMax", "UnitInRange", "UnitInVehicle", "UnitIsBossMob", "UnitIsConnected",
    "UnitIsDead", "UnitIsDeadOrGhost", "UnitIsFriend", "UnitIsGhost", "UnitIsGroupAssistant",
    "UnitIsGroupLeader", "UnitIsPVP", "UnitIsPlayer", "UnitIsUnit", "UnitIsVisible", "UnitLevel", "UnitName",
    "UnitNameUnmodified", "UnitOnTaxi", "UnitPVPName", "UnitPower", "UnitPowerMax", "UnitPowerPercent",
    "UnitPowerType", "UnitRace", "UnitReaction", "UnitSex", "UnitThreatSituation", "UnitXP", "UnitXPMax",
    "UpdateAddOnMemoryUsage", "UpdateMicroButtons", "VehicleExit", "WOW_PROJECT_CAMELOT", "WOW_PROJECT_CLASSIC",
    "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE", "WorldFrame", "XP", "YES", "bit", "date", "debugstack",
    "geterrorhandler", "hooksecurefunc", "issecretvalue", "issecurevariable", "securecallfunction",
    "seterrorhandler", "strfind", "strjoin", "strlen", "strlenutf8", "strmatch", "strsplit", "strsub", "strtrim",
    "strupper", "tContains", "time", "tinsert", "tremove", "wipe",
}
