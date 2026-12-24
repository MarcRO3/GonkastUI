-- Run from the root of the repository: lua5.1 tests/mail.lua
-- Runs the real Mail.lua against a made-up mailbox.
local frames={}
local inbox, log, popup, tip
local mt={}
local function F()
  local o={scripts={},shown=true,text=""}; frames[#frames+1]=o; return setmetatable(o,mt)
end
local M={ SetScript=function(s,k,f) s.scripts[k]=f end, HookScript=function(s,k,f) s.scripts["h"..k]=f end,
 Show=function(s) s.shown=true end, Hide=function(s) s.shown=false end, SetShown=function(s,v) s.shown=v and true or false end,
 IsShown=function(s) return s.shown end, SetText=function(s,t) s.text=t end, GetText=function(s) return s.text end,
 CreateTexture=F, CreateFontString=F, GetHeight=function() return 100 end, GetWidth=function() return 100 end, GetStringHeight=function() return 10 end,
 GetFrameLevel=function() return 1 end, HasFocus=function() return false end }
mt.__index=function(_,k) if M[k] then return M[k] end if type(k)=="string" and k:match("^%u") then return function() end end end
CreateFrame=function() return F() end
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
strtrim=function(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
tinsert,tremove,time=table.insert,table.remove,os.time
CloseMail=function() end
InCombatLockdown=function() return false end; HideUIPanel=function() end
StaticPopupDialogs={}; GameTooltip=F(); GameTooltip.SetInboxItem=function(_,i,s) tip=inbox[i].items[s] end; GameTooltip.Hide=function() tip=nil end; MailFrame=F(); PlaySound=function() end
hooksecurefunc=function() end
UnitName=function() return "Me" end; GetRealmName=function() return "R" end
IsModifiedClick=function() return false end; GetMoney=function() return 1e9 end; GetSendMailPrice=function() return 30 end
HasSendMailItem=function() return false end; SetSendMailCOD=function() end SetSendMailMoney=SetSendMailCOD
C_Container={CalculateTotalNumberOfFreeBagSlots=function() return 9 end}
local timers={}; C_Timer={After=function(d,f) timers[#timers+1]={d,f} end}
local function run(max) local t=timers; timers={}; for _,x in ipairs(t) do if x[1]<=max then x[2]() else timers[#timers+1]=x end end end
GetInboxNumItems=function() return #inbox,#inbox end
GetInboxHeaderInfo=function(i) local m=inbox[i]; return nil,nil,m.from,m.subject,m.money or 0,m.cod or 0,20,#m.items,true,false,false,true,false end
HasInboxItem=function(i,s) return inbox[i].items[s]~=nil end
GetInboxItem=function(i,s) return inbox[i].items[s],1,"t",1,1 end
GetInboxText=function(i) return nil,nil,nil,false,false,false end
InboxItemCanDelete=function(i) return false end
local function rec(n) return function(i,s) log[#log+1]=n.." -> "..inbox[i].id..((inbox[i].cod or 0)>0 and " (COD "..inbox[i].cod..")" or "") end end
ReturnInboxItem=rec"ReturnInboxItem"; TakeInboxItem=rec"TakeInboxItem"; TakeInboxMoney=rec"TakeInboxMoney"; AutoLootMailItem=rec"AutoLootMailItem"; DeleteInboxItem=rec"DeleteInboxItem"
StaticPopup_Show=function(n,_,_,data) log[#log+1]="popup "..n; popup={StaticPopupDialogs[n],data} end; StaticPopup_Hide=function() end
SendMail=function(to) log[#log+1]="SendMail "..to end
local V
local K=setmetatable({PAD=1,STRIP=1,STRIP_Y=1,GOLD={1,1,1},RED={1,1,1},QUALITY={[1]={1,1,1}},
 Call=function(f,...) if type(f)~="function" then return end local ok,a,b=pcall(f,...) if ok then return a,b end end,
 Money=function(v) return tostring(v) end, Width=function() return 10 end, Header=function(w) w.head,w.box,w.edit,w.free=F(),F(),F(),F() end,
 Window=function() V=F(); V.shown=false; return V end,
 Scroller=function(t) t.child=F(); t.Fit=function() end; t.Top=function() end end},
 {__index=function() return function() return F() end end})
K.Medal=function() local m=F(); m.icon,m.face,m.label=F(),F(),F(); return m end
K.NavTab=function(_,_,_,_,click) local b=F(); b.on,b.off,b.text=F(),F(),F(); b:SetScript("OnClick",click); return b end
local C=setmetatable({Slot=function() return F(),F(),F() end},{__index=function() return function() return nil end end})
local mod
local ns={Canvas=C,WindowKit={Say=function(t) log[#log+1]="say "..t end},API={IsSafeString=function(v) return type(v)=="string" end},
 NewModule=function() mod={db={profile={point=false},factionrealm={chars={},recent={},gone={}},sv={}}}; return mod end,
 GetModule=function() return {IsEnabled=function() return true end,kit=K} end, db={sv={}}}
log={}; inbox={}
assert(loadfile("Components/Bags/Mail.lua"))("GonkastUI",ns)
mod.OnEnable()
local ev; for _,f in ipairs(frames) do if f.scripts.OnEvent then ev=f end end
local rowsOf=function() local r={} for _,f in ipairs(frames) do if f.minis then r[#r+1]=f end end return r end
local function open(t) inbox=t; log={}; V.shown=true; V.scripts.OnShow() end
local function fire(e) ev.scripts.OnEvent(ev,e) end


local function update() fire("MAIL_INBOX_UPDATE") run(0.05) end
local function row(i, mouse) local r = rowsOf()[i] r.scripts.OnClick(r, mouse or "LeftButton") end
local function twins(a, b)
    return { { id = "one", from = "Ana", subject = "No subject", items = { a } }, { id = "two", from = "Ana", subject = "No subject", items = { b } } }
end
local function is(...)
    local want = table.concat({ ... }, "; ")
    local got = table.concat(log, "; ")
    if want ~= got then error("expected [" .. want .. "], got [" .. got .. "]", 2) end
end

local tests = {}

tests["Return after the open letter is gone does not touch its twin"] = function()
    open(twins("Linen", "Sword"))
    row(1)
    V.letter.take.scripts.OnClick()
    table.remove(inbox, 1)
    update()
    V.letter.drop.scripts.OnClick()
    is("AutoLootMailItem -> one")
    assert(not V.letter.body.shown, "no letter should be open")
end

tests["the open letter stays open while others change"] = function()
    open(twins("Linen", "Sword"))
    table.insert(inbox, 1, { id = "other", from = "Bob", subject = "x", items = {} })
    update()
    row(3)
    table.remove(inbox, 1)
    inbox[2].items = {}
    update()
    V.letter.drop.scripts.OnClick()
    is("ReturnInboxItem -> two")
end

tests["a click on a letter that moved does not reach the one in its place"] = function()
    local function moved()
        open({ { id = "free", from = "Ana", subject = "x", money = 5, items = { "Linen" } }, { id = "cod", from = "Bob", subject = "y", cod = 500000, items = { "Junk" } } })
        row(1)
        local mini = rowsOf()[1].minis[1]
        table.remove(inbox, 1)
        fire("MAIL_INBOX_UPDATE")
        return mini
    end
    local mini = moved()
    mini.scripts.OnClick(mini)
    is()
    moved() row(1, "RightButton") is()
    moved() V.letter.take.scripts.OnClick() is()
    moved() V.letter.drop.scripts.OnClick() is()
    moved() V.letter.cash.scripts.OnClick() is()
    run(0.05)
end

tests["taking an item still works, and paying asks first"] = function()
    open({ { id = "free", from = "Ana", subject = "x", items = { "Linen" } }, { id = "cod", from = "Bob", subject = "y", cod = 5, items = { "Junk" } } })
    for i = 1, 2 do local s = rowsOf()[i].minis[1] s.scripts.OnClick(s) end
    is("TakeInboxItem -> free", "popup GONKASTUI_MAIL_PAY")
    table.remove(inbox, 1)
    update()
    popup[1].OnAccept(nil, popup[2])
    is("TakeInboxItem -> free", "popup GONKASTUI_MAIL_PAY", "AutoLootMailItem -> cod (COD 5)")
end

tests["the tooltip follows the item under the mouse"] = function()
    open({ { id = "free", from = "Ana", subject = "x", items = { "Linen", "Silk" } } })
    local s = rowsOf()[1].minis[1]
    s.scripts.OnEnter(s)
    assert(tip == "Linen")
    inbox[1].items = { "Silk" }
    update()
    s:UpdateTooltip()
    assert(tip == "Silk")
    inbox[1].items = {}
    update()
    s:UpdateTooltip()
    assert(tip == nil)
end

local NO_ANSWER = "say No answer. Check the name."
local function late()
    open({})
    V.tabs[2].scripts.OnClick()
    V.send.to:SetText("Bob")
    V.medal.scripts.OnClick(V.medal)
    run(12)
end

tests["an answer after the wait still clears the form"] = function()
    late()
    fire("MAIL_SEND_SUCCESS")
    assert(V.send.to:GetText() == "")
    V.medal.scripts.OnClick(V.medal)
    is("SendMail Bob", NO_ANSWER, "say Who is it for?")
end

tests["a late answer keeps a new draft"] = function()
    late()
    V.send.to:SetText("Eve")
    fire("MAIL_SEND_SUCCESS")
    assert(V.send.to:GetText() == "Eve")
    V.medal.scripts.OnClick(V.medal)
    is("SendMail Bob", NO_ANSWER, "SendMail Eve")
end

tests["what is typed while waiting is kept"] = function()
    open({})
    V.tabs[2].scripts.OnClick()
    V.send.to:SetText("Bob")
    V.medal.scripts.OnClick(V.medal)
    V.send.to:SetText("Eve")
    run(12)
    fire("MAIL_SEND_SUCCESS")
    assert(V.send.to:GetText() == "Eve")
end

tests["sending again without an answer asks first"] = function()
    late()
    V.medal.scripts.OnClick(V.medal)
    is("SendMail Bob", NO_ANSWER, "popup GONKASTUI_MAIL_AGAIN")
    popup[1].OnAccept()
    is("SendMail Bob", NO_ANSWER, "popup GONKASTUI_MAIL_AGAIN", "SendMail Bob")
end

tests["after an error it can be sent again without asking"] = function()
    late()
    fire("MAIL_FAILED")
    V.medal.scripts.OnClick(V.medal)
    is("SendMail Bob", NO_ANSWER, "SendMail Bob")
end

local failed = 0
for name, test in pairs(tests) do
    V.scripts.OnHide()
    V.shown = false
    run(99)
    local ok, err = pcall(test)
    print((ok and "ok    " or "FAIL  ") .. name .. (ok and "" or "\n      " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
os.exit(failed == 0 and 0 or 1)
