-- Run from the root of the repository: lua5.1 tests/migrations.lua
local ns = {}
assert(loadfile("Core/Migrations.lua"))("GonkastUI", ns)
local steps = ns.MigrationSteps

local function Saved(version)
    return {
        global = { version = version },
        profiles = { Default = { skin = "iron" }, Alt = { skin = "winter" } },
        namespaces = { Bags = { profiles = { Default = { scale = 1.2 }, Alt = {} } } },
    }
end

local tests = {}

tests["fresh installs and current settings are left alone"] = function()
    assert(ns.Migrate(nil, 3) == nil)
    local empty, current, newer = {}, Saved(3), Saved(4)
    assert(ns.Migrate(empty, 3) == empty)
    assert(ns.Migrate(current, 3) == current)
    assert(ns.Migrate(newer, 3) == newer and newer.global.version == 4)
end

tests["steps run in order, in every profile, and keep the rest"] = function()
    steps[2] = function(sv) ns.EachProfile(sv, "Bags", function(p) p.size, p.scale = p.scale, nil end) end
    steps[3] = function(sv)
        ns.EachProfile(sv, "Bags", function(p) p.size = p.size and p.size * 100 end)
        ns.EachProfile(sv, nil, function(p) p.theme, p.skin = p.skin, nil end)
    end
    local new, err = ns.Migrate(Saved(1), 3)
    assert(not err and new.global.version == 3)
    assert(new.namespaces.Bags.profiles.Default.size == 120)
    assert(new.namespaces.Bags.profiles.Default.scale == nil)
    assert(new.profiles.Default.theme == "iron" and new.profiles.Alt.theme == "winter")
    assert(ns.Migrate(Saved(2), 3).namespaces.Bags.profiles.Default.scale == 1.2)
end

tests["a version without a step keeps the settings"] = function()
    local new, err = ns.Migrate(Saved(1), 2)
    assert(not err and new.global.version == 2 and new.profiles.Default.skin == "iron")
end

tests["a failed step changes nothing"] = function()
    steps[2] = function(sv) sv.profiles.Default.skin = "broken" end
    steps[3] = function() error("boom") end
    local old = Saved(1)
    local new, err = ns.Migrate(old, 3)
    assert(new == old and err:find("boom"))
    assert(old.global.version == 1 and old.profiles.Default.skin == "iron")
end

tests["a module that was never saved is skipped"] = function()
    ns.EachProfile(Saved(1), "Loot", function() error("should not run") end)
    ns.EachProfile({}, nil, function() error("should not run") end)
end

local failed = 0
for name, test in pairs(tests) do
    for k in pairs(steps) do steps[k] = nil end
    local ok, err = pcall(test)
    print((ok and "ok    " or "FAIL  ") .. name .. (ok and "" or "\n      " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
os.exit(failed == 0 and 0 or 1)
