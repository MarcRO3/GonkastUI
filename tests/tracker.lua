-- Run from the root of the repository: lua5.1 tests/tracker.lua
-- Runs the real Tracker.lua with made-up quests.
local F,frames=dofile("tests/frames.lua")
local combat,timers,waits,calls=false,{},{},0
CreateFrame=function() local f=F();  f.GetTop=function() return 1000 end f.GetLeft=function() return 0 end f.GetEffectiveScale=function() return 1 end
 f.SetAttribute=function(s,k,v) assert(not combat); s["@"..k]=v end return f end
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
hooksecurefunc=function() end; CreateColor=function() end; GetTime=function() return 0 end; InCombatLockdown=function() return combat end
GameTooltip=CreateFrame(); GameTooltip_Hide=function() end; IsInInstance=function() return false end
GameTooltip.SetQuestLogSpecialItem=function(_,i) TIP=i end
C_Timer={After=function(d,f) timers[#timers+1]=f waits[#waits+1]=d end,NewTicker=function() return {Cancel=function() end} end}
local function run() local t=timers timers={} for _,f in ipairs(t) do f() end end
local log={}
local tasks={}
local function count(f) return function(...) calls=calls+1 return f(...) end end
local function idx(id) for i,q in ipairs(log) do if q.id==id then return i end end end
C_QuestLog={GetNumQuestWatches=count(function() local n=0 for _,q in ipairs(log) do if not q.isHeader then n=n+1 end end return n end),
 GetQuestIDForQuestWatchIndex=count(function(i) local n=0 for _,q in ipairs(log) do if not q.isHeader then n=n+1 if n==i then return q.id end end end end),
 GetTitleForQuestID=count(function(id) if tasks[id] then return tasks[id] end local i=idx(id) return i and log[i].title end),
 GetLogIndexForQuestID=count(idx),GetNumQuestLogEntries=count(function() return #log end),GetInfo=count(function(i) return log[i] end),GetQuestObjectives=count(function(id) return {{text="0/5 things",numFulfilled=0,numRequired=5,type="monster"}} end),
 IsFailed=function(id) return id==FAIL end,IsComplete=count(function() end),ReadyForTurnIn=count(function() end)}
GetTasksTable=function() local t={} for id in pairs(tasks) do t[#t+1]=id end return t end; GetTaskInfo=function() return true end
GetQuestLogSpecialItemInfo=function(i) local q=log[i] if q and q.item then return q.item,"tex",1 end end
GetQuestLogSpecialItemCooldown=function(i) CDIDX=i return 0,0,1 end
local C=setmetatable({Get=function(n) local y=n:find("quest2") and 240 or n:find("quest1") and 200 or n:find("zone1") and 180 or 100 return {x=20,y=y,w=30,h=30,font=12} end,
 Texture=function() end,TEXT={small=12},STATUS_ICONS={},Color=function() return {1,1,1} end,
 Group=function() return CreateFrame() end,Image=function() return F() end,IconShadow=function() return F() end,HexIcons=function() return false end},{__index=function() return function() end end})
local M; local api={GetMedia=function() end,IsSafeNumber=function(v) return type(v)=="number" and v~=SECRET end,IsSafeString=function(v) return type(v)=="string" end,IsSafeBool=function(v) return type(v)=="boolean" end}
local ns={Canvas=C,API=api,Blizzard={Through=function() end},NewModule=function() M={db={profile={maxQuests=2,background=0}}} return M end}
assert(loadfile("Components/Tracker/Tracker.lua"))("GonkastUI",ns)

local function Quests(n)
    local t = { { isHeader = true, title = "Zone" } }
    for i = 1, n do t[i + 1] = { id = i, title = "Q" .. i } end
    return t
end
log = Quests(5)
M:OnEnable()
run()
local ev
for _, f in ipairs(frames) do if f.scripts.OnEvent then ev = f end end
local function fire(e) ev.scripts.OnEvent(ev, e) end
local function now(e) fire(e or "QUEST_LOG_UPDATE") run() end
local function wheel(n) for _ = 1, n do M.hot.scripts.OnMouseWheel(M.hot, -1) end end
local function shows(...)
    local got = {}
    for i, r in ipairs(M.rows) do got[i] = r.frame.shown and r.title.text or "-" end
    local want = table.concat({ ... }, " ")
    got = table.concat(got, " ")
    if got ~= want then error("expected [" .. want .. "], got [" .. got .. "]", 2) end
end

local tests = {}

tests["a new objective nearby brings the list back to the top"] = function()
    shows("Q2", "Q3")
    wheel(2)
    shows("Q4", "Q5")
    tasks[99] = "Bonus"
    now()
    shows("Bonus", "Q2")
    wheel(1)
    now()
    shows("Q2", "Q3")
end

tests["a scrolled list stays on its quest"] = function()
    wheel(2)
    table.remove(log, 3)
    now()
    shows("Q4", "Q5")
    table.insert(log, 3, { id = 8, title = "Q8" })
    now()
    shows("Q4", "Q5")
    table.remove(log, 5)
    now()
    shows("Q5", "Q8")
end

tests["changing zone goes back to the top"] = function()
    wheel(2)
    now("ZONE_CHANGED_NEW_AREA")
    shows("Q2", "Q3")
end

tests["an item button follows its quest in combat"] = function()
    log[2].item, log[3].item = "item1", "item2"
    now()
    local b = M.items[0]
    assert(b["@item"] == "item1" and b.logIndex == 2)
    combat = true
    table.insert(log, 2, { id = 7, title = "Q7", item = "item7" })
    C_SuperTrack = { GetSuperTrackedQuestID = function() return 1 end }
    now()
    b.scripts.OnEnter(b)
    assert(b["@item"] == "item1" and log[TIP].id == 1 and b.logIndex == 3)
    table.remove(log, 3)
    TIP = nil
    now()
    b.scripts.OnEnter(b)
    assert(TIP == nil, "its quest is gone")
end

local function Dungeon()
    Enum = { WorldElapsedTimerTypes = { ChallengeMode = 1 } }
    LE_SCENARIO_TYPE_CHALLENGE_MODE = 8
    C_Scenario = {
        GetInfo = function() return "Dungeon", 1, 1, 0, nil, nil, nil, nil, nil, 8 end,
        GetStepInfo = function() return "a", "b", 0 end,
    }
    C_ChallengeMode = { GetActiveChallengeMapID = function() return 1 end, GetMapUIInfo = function() return "x", 1, 1800 end }
    GetWorldElapsedTimers = function() return 1 end
end

tests["a time the game does not give is left empty"] = function()
    Dungeon()
    SECRET = 777
    GetWorldElapsedTime = function() return 1, SECRET, 1 end
    now()
    local l = M.header.lines[1]
    assert(l.text.text == "Time left" and l.count.text == "", l.count.text)
    GetWorldElapsedTime = function() return 1, 60, 1 end
    now()
    assert(l.count.text == "29:00", l.count.text)
end

tests["failed quests say so"] = function()
    FAIL = 1
    now()
    assert(M.header.lines[1].text.text == "Failed" and M.header.lines[1].count.text == "")
    FAIL = 2
    now()
    assert(M.header.lines[1].text.text == "things" and M.rows[1].objective.text == "Failed" and M.rows[1].count.text == "")
end

tests["a refresh reads each quest log entry once"] = function()
    log = Quests(25)
    local reads, get = 0, C_QuestLog.GetInfo
    C_QuestLog.GetInfo = function(i) reads = reads + 1 return get(i) end
    now()
    C_QuestLog.GetInfo = get
    assert(reads == #log, reads)
end

tests["widgets wait longer, but not for other changes"] = function()
    Dungeon()
    GetWorldElapsedTime = function() return 1, 60, 1 end
    now()
    waits = {}
    for _ = 1, 20 do fire("UPDATE_UI_WIDGET") end
    assert(#waits == 1 and waits[1] == 0.5)
    fire("QUEST_LOG_UPDATE")
    assert(#waits == 2 and waits[2] == 0.1)
    timers[2]()
    calls = 0
    timers[1]()
    assert(calls == 0, "already refreshed")
    timers = {}
end

local failed = 0
for name, test in pairs(tests) do
    combat, tasks, log, FAIL, C_SuperTrack, C_Scenario, SECRET = false, {}, Quests(5), nil, nil, nil, nil
    M.offset, M.anchor, M.near = 0, nil, nil
    run()
    now()
    local ok, err = pcall(test)
    print((ok and "ok    " or "FAIL  ") .. name .. (ok and "" or "\n      " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
os.exit(failed == 0 and 0 or 1)
