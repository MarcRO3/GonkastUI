-- Stand-ins for the game's frames: they keep their scripts, text and visibility and ignore the rest.
local frames={}
local mt={}
local function F()
  local o={scripts={},shown=true,text=""}; frames[#frames+1]=o; return setmetatable(o,mt)
end
local M={ SetScript=function(s,k,f) s.scripts[k]=f end, HookScript=function(s,k,f) s.scripts["h"..k]=f end,
 Show=function(s) s.shown=true end, Hide=function(s) s.shown=false end, SetShown=function(s,v) s.shown=v and true or false end,
 IsShown=function(s) return s.shown end, SetText=function(s,t) s.text=t end, GetText=function(s) return s.text end,
 CreateTexture=F, CreateMaskTexture=F, CreateFontString=F, GetHeight=function() return 100 end, GetWidth=function() return 100 end, GetStringWidth=function() return 10 end, GetStringHeight=function() return 10 end,
 GetFrameLevel=function() return 1 end, HasFocus=function() return false end }
mt.__index=function(_,k) if M[k] then return M[k] end if type(k)=="string" and k:match("^%u") then return function() end end end
return F, frames
