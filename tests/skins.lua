-- Run from the root of the repository: lua5.1 tests/skins.lua
-- Loads every skin in the .toc and checks that it is complete and that its pictures exist.
local ns, failed = { Canvas = {} }, 0
assert(loadfile("Core/Layouts.lua"))("GonkastUI", ns)
for line in io.lines("GonkastUI.toc") do
    local path = line:match("^(Layouts\\Data\\.-%.lua)%s*$")
    if path then assert(loadfile((path:gsub("\\", "/"))))("GonkastUI", ns) end
end

local listed = {}
for line in io.lines("Core/Canvas.lua") do
    local list = line:match("^C%.Skins = (.+)$")
    if list then for key in list:gmatch('{ "(%l+)",') do listed[#listed + 1] = key end end
end
assert(#listed > 0, "no skins found")

local function Exists(path)
    path = "Media/" .. path:gsub("\\", "/")
    local file = io.open(path) or io.open(path .. ".tga")
    if file then file:close() end
    return file ~= nil
end

local function Missing(value, out)
    for k, v in pairs(value) do
        if type(v) == "table" then Missing(v, out)
        elseif k == "path" and not Exists(v) then out[#out + 1] = v end
    end
    return out
end

local function Foreign(value, skin, out)
    for _, v in pairs(value) do
        if type(v) == "table" then Foreign(v, skin, out)
        elseif type(v) == "string" and v:find("^Theme\\") and not v:find("^Theme\\" .. skin .. "\\") then out[#out + 1] = v end
    end
    return out
end

for _, skin in ipairs(listed) do
    local bad = {}
    for _, name in ipairs({ "Canvas", "Textures", "Skin", "OptionsArt", "CombatArt" }) do
        if not ns.GetConfig(name, skin) then bad[#bad + 1] = "no " .. name end
    end
    if #bad == 0 then
        Missing(ns.GetConfig("Textures", skin), bad)
        if skin == "ice" or skin == "lava" then Foreign(ns.GetConfig("Textures", skin), skin, bad) end
    end
    print((#bad == 0 and "ok    " or "FAIL  ") .. skin .. (#bad > 0 and ": " .. table.concat(bad, ", ") or ""))
    if #bad > 0 then failed = failed + 1 end
end

for _, skin in ipairs({ "ice", "lava" }) do
    local own = ns.GetConfig("Canvas", skin).el ~= ns.GetConfig("Canvas", "iron").el
        and ns.GetConfig("Skin", skin).hall == skin and ns.GetConfig("Skin", "iron").hall == "iron"
    print((own and "ok    " or "FAIL  ") .. skin .. " doesn't touch iron")
    if not own then failed = failed + 1 end
end
if failed > 0 then os.exit(1) end
