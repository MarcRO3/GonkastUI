local _, ns = ...

-- Black Ice is Black Iron with its art in blue: the same shapes and places, with its own pictures.
local FROM, TO = "^Theme\\iron\\", "Theme\\ice\\"
local function Copy(value)
    if type(value) == "string" then return (value:gsub(FROM, TO)) end
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = Copy(v) end
    return out
end

for _, name in ipairs({ "Canvas", "Textures", "OptionsArt", "CombatArt" }) do
    ns.RegisterSkin("ice", name, Copy(ns.GetConfig(name, "iron")))
end

local skin = Copy(ns.GetConfig("Skin", "iron"))
skin.line = { 0.40, 0.62, 0.78 }
skin.hall = "ice"
ns.RegisterSkin("ice", "Skin", skin)
