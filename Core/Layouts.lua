local _, ns = ...

local skins = {}
ns.RegisterSkin = function(skin, name, config)
    skins[skin] = skins[skin] or {}
    skins[skin][name] = config
end

ns.GetConfig = function(name, skin)
    local s = ns.Canvas and skins[skin or ns.Canvas.Skin()]
    return s and s[name]
end

-- A skin with the shapes and places of another one and its own pictures. Call it after the other skin is loaded.
local function Copy(value, from, to)
    if type(value) == "string" then return (value:gsub(from, to)) end
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = Copy(v, from, to) end
    return out
end

ns.CopySkin = function(source, skin, line)
    local from, to = "^Theme\\" .. source .. "\\", "Theme\\" .. skin .. "\\"
    for name, config in pairs(skins[source]) do
        ns.RegisterSkin(skin, name, Copy(config, from, to))
    end
    skins[skin].Skin.line, skins[skin].Skin.hall = line, skin
end
