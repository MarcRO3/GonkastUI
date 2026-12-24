local _, ns = ...

-- Carries saved settings over when their structure changes, instead of resetting them.
--
-- To change the structure: add 1 to ns.SETTINGS_VERSION in Core.lua and write the step that
-- reaches that number here. It gets the raw GonkastUIDB, before AceDB opens it, so values left
-- at their default are missing (nil). It has to cover every profile, not only the one in use:
--
--   steps[2] = function(sv)
--       ns.EachProfile(sv, "Bags", function(p) p.size, p.scale = p.scale, nil end)
--   end
--
-- Never edit or remove a step already released. New defaults alone need no step.

local steps = {}
ns.MigrationSteps = steps

local function Copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = Copy(x) end
    return out
end

-- module: the module's name, or nil for the addon's own settings
ns.EachProfile = function(sv, module, fn)
    local db = sv
    if module then db = type(sv.namespaces) == "table" and sv.namespaces[module] end
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return end
    for name, profile in pairs(db.profiles) do
        if type(profile) == "table" then fn(profile, name) end
    end
end

-- Returns the settings to use, and the error if a step failed. All or nothing: after an error the
-- settings are the ones from before, with their old version, so the next login tries again.
ns.Migrate = function(sv, target)
    local version = type(sv) == "table" and type(sv.global) == "table" and sv.global.version
    if type(version) ~= "number" or version < 1 or version >= target then return sv end
    local new = Copy(sv)
    for v = version + 1, target do
        if steps[v] then
            local ok, err = pcall(steps[v], new)
            if not ok then return sv, err end
        end
    end
    new.global.version = target
    return new
end
