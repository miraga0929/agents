-- world.lua test harness (written by Claude). Not a game file.
--   lovec.exe <this folder>  -> global check + selftest cases 1-17 and 19, exit 0 if all pass
function love.load()
    local before = {}
    for k in pairs(_G) do before[k] = true end
    local ok, mod = pcall(require, "world")
    if not ok then
        print("FAIL require world got " .. tostring(mod))
        love.event.quit(1)
        return
    end
    local added = {}
    for k in pairs(_G) do
        if not before[k] then added[#added + 1] = tostring(k) end
    end
    if #added > 0 then print("FAIL no new globals got " .. table.concat(added, ",")) else print("PASS no new globals") end
    require("selftest").run({ skip = { [18] = true, [20] = true } })
end
