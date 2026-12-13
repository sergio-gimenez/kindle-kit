-- Merge a kindle-kit profile into KOReader's settings, keeping everything else.
-- Run from the KOReader directory with KOReader stopped:
--   cd /mnt/us/koreader && ./luajit /mnt/us/kindle-kit/setup.lua /mnt/us/kindle-kit/profile
require("setupkoenv")
local LuaSettings = require("luasettings")
local lfs = require("libs/libkoreader-lfs")

local src = assert(arg[1], "usage: setup.lua <profile dir>")

-- profile file -> KOReader settings file (relative to the KOReader directory)
local targets = {
    { "settings.reader.lua",       "settings.reader.lua" },
    { "opdsplus.lua",              "settings/opdsplus.lua" },
    { "kosync.lua",                "settings/kosync.lua" },
    { "simpleui/sui_settings.lua", "settings/simpleui/sui_settings.lua" },
}

local function merge(from, to)
    local ok, tbl = pcall(dofile, from)
    assert(ok and type(tbl) == "table", "cannot read " .. from .. ": " .. tostring(tbl))
    local s = LuaSettings:open(to)
    for k, v in pairs(tbl) do
        s:saveSetting(k, v)
    end
    s:flush()
end

for _, t in ipairs(targets) do
    local from = src .. "/" .. t[1]
    if lfs.attributes(from, "mode") == "file" then
        merge(from, t[2])
        print("merged " .. t[2])
    else
        print("skip " .. t[1])
    end
end
print("OK")
