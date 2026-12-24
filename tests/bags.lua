-- Run from the root of the repository: lua5.1 tests/bags.lua
-- Runs the real Kit.lua and Bags.lua with made-up items.
local F, frames = dofile("tests/frames.lua")

local combat, calls, bag, body = false, { cooldown = 0, scroll = 0, stop = 0, pass = 0 }, {}, {}
CreateFrame = function(_, _, parent)
    local f = F()
    f.GetParent = function() return parent end
    f.GetRegions = function() end
    f.GetEffectiveScale = function() return 1 end
    f.GetLeft = function() return 10 end
    f.GetBottom = function() return 10 end
    f.SetVerticalScroll = function(self, v) self.at, calls.scroll = v, calls.scroll + 1 end
    f.StopMovingOrSizing = function() calls.stop = calls.stop + 1 end
    f.SetPassThroughButtons = function() assert(not combat, "blocked in combat") calls.pass = calls.pass + 1 end
    f.IsMouseOver = function() return false end
    return f
end
UIParent, GameTooltip = CreateFrame(), CreateFrame()
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
strtrim = function(s) return s end
CreateColor = function() end
PlaySound, hooksecurefunc = CreateColor, CreateColor
GetTime = function() return 0 end
GetMoney = GetTime
InCombatLockdown = function() return combat end
C_Timer = { After = function() end }
NUM_BAG_SLOTS = 0

-- id = { level, equip, class, subclass }
local ITEMS = {
    plate = { 10, "INVTYPE_CHEST", 4, 4 }, cloth = { 20, "INVTYPE_CHEST", 4, 1 }, plate2 = { 15, "INVTYPE_CHEST", 4, 4 },
    robe = { 5, "INVTYPE_ROBE", 4, 1 }, cloak = { 10, "INVTYPE_CLOAK", 4, 1 }, cloak2 = { 20, "INVTYPE_CLOAK", 4, 1 },
    ring = { 10, "INVTYPE_FINGER", 4, 0 }, ring2 = { 20, "INVTYPE_FINGER", 4, 0 },
}
local function Of(id) return ITEMS[id] or { 1, "", 7, 0 } end
C_Item = {
    GetItemInfo = function(id) return id, id, 2, Of(id)[1], 1, "kind", "sub", 1, "", "icon", 1 end,
    GetItemInfoInstant = function(id) local i = Of(id) return id, "kind", "sub", i[2], "icon", i[3], i[4] end,
    GetDetailedItemLevelInfo = function(id) return Of(id)[1] end,
}
C_Container = {
    GetContainerNumSlots = function(b) return b == 0 and #bag or 0 end,
    GetContainerNumFreeSlots = function() return 0 end,
    GetContainerItemInfo = function(_, slot) return bag[slot] and { itemID = bag[slot], hyperlink = bag[slot], quality = 2, stackCount = 1 } end,
    GetContainerItemCooldown = function() calls.cooldown = calls.cooldown + 1 return 0, 0 end,
    ContainerIDToInventoryID = function() end,
}
GetInventoryItemLink = function(_, slot) return body[slot] end
GetInventoryItemID = GetInventoryItemLink

local WHITE = { 1, 1, 1 }
local C = setmetatable({
    QUALITY = setmetatable({}, { __index = function() return WHITE end }),
    Color = function() return WHITE end, Root = function() return UIParent end,
    Slot = function() return F(), F(), F(), 10 end,
}, { __index = function() return function() end end })
local M
local ns = {
    Canvas = C, API = {}, GetConfig = function() end, EscClose = function() end,
    NewModule = function() M = { db = { profile = { view = "grid", collapsed = {}, favorites = {}, scale = 1 }, char = { arrived = {}, last = 0 } } } return M end,
}
assert(loadfile("Components/Bags/Kit.lua"))("GonkastUI", ns)
assert(loadfile("Components/Bags/Bags.lua"))("GonkastUI", ns)
M:OnEnable()
local win = ns.WindowKit.windows[1]
local events
for _, f in ipairs(frames) do if f.scripts.OnEvent then events = f end end

local function Open(items, worn)
    bag, body = items, worn or {}
    win.shown = true
    win.scripts.OnShow()
end
local function Many(n)
    local t = {}
    for i = 1, n do t[i] = "thing" .. i end
    return t
end
local function Arrow(id, worn)
    Open({ id }, worn)
    return win.cells[1].item.up
end

local tests = {}

tests["the arrow skips armor lighter than what you wear"] = function()
    assert(not Arrow("cloth", { [5] = "plate" }))
    assert(Arrow("plate2", { [5] = "plate" }))
    assert(Arrow("cloth", { [5] = "robe" }))
    assert(Arrow("plate2", { [5] = "robe" }))
    assert(Arrow("cloth", {}))
    assert(Arrow("cloth", { [5] = "robe" }), "the item is remembered, what you wear is not")
    assert(not Arrow("cloth", { [5] = "plate" }))
end

tests["cloaks and rings only compare the level"] = function()
    assert(Arrow("cloak2", { [15] = "cloak" }))
    assert(Arrow("ring2", { [11] = "ring", [12] = "ring" }))
    assert(not Arrow("ring", { [11] = "ring2", [12] = "ring2" }))
end

tests["the wheel moves the grid without drawing it again"] = function()
    Open(Many(400))
    local wheel, drawn = win.panel.scripts.OnMouseWheel, calls.cooldown
    wheel(win.panel, 1)
    assert(win.scroll.at == 0, "above the top")
    wheel(win.panel, -1)
    assert(win.scroll.at == 44, win.scroll.at)
    wheel(win.panel, -1000)
    local last = win.scroll.at
    wheel(win.panel, -1)
    assert(win.scroll.at == last and last > 44, "past the bottom")
    wheel(win.panel, 1)
    assert(win.scroll.at == last - 44)
    assert(calls.cooldown == drawn, "cells were drawn again")
end

tests["a grid that fits does not move"] = function()
    Open(Many(3))
    win.panel.scripts.OnMouseWheel(win.panel, -1)
    assert(win.scroll.at == 0)
end

tests["the list still fills its rows with the wheel"] = function()
    M.db.profile.view = "list"
    Open(Many(60))
    local before = win.rows[2].item
    win.panel.scripts.OnMouseWheel(win.panel, -1)
    assert(win.rows[2].item ~= before)
    M.db.profile.view = "grid"
end

tests["stars made in combat let the right click through afterwards"] = function()
    Open(Many(1))
    combat = true
    local passed, cells = calls.pass, #win.cells
    Open(Many(cells + 5))
    assert(calls.pass == passed)
    combat = false
    events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED")
    assert(calls.pass == passed + 5)
    events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED")
    assert(calls.pass == passed + 5, "only once")
end

tests["a window closed while dragged stops moving"] = function()
    local head, stops = win.head.scripts, calls.stop
    head.OnHide()
    assert(calls.stop == stops)
    head.OnDragStart()
    head.OnHide()
    head.OnDragStop()
    assert(calls.stop == stops + 1 and M.db.profile.point[3] == 10)
end

local failed = 0
for name, test in pairs(tests) do
    combat = false
    local ok, err = pcall(test)
    print((ok and "ok    " or "FAIL  ") .. name .. (ok and "" or "\n      " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
os.exit(failed == 0 and 0 or 1)
