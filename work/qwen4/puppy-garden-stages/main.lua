-- stages.lua checker (written by Claude from game_plan.md 5.5). Not a game file.
-- Independent of world.lua.  lovec.exe <this folder>  -> prints PASS/FAIL per check and STAGECHECK n/m
local passed, total = 0, 0
local function check(name, ok, detail)
    total = total + 1
    if ok then passed = passed + 1; print("PASS " .. name) else print("FAIL " .. name .. " got " .. tostring(detail)) end
end

local ALLOWED = { ["."] = 1, S = 1, T = 1, F = 1, P = 1, L = 1, B = 1, O = 1, H = 1 }
local SPEC = {
    { name = "Backyard", kinds = "bones,home", B = { 3, 3 }, O = { 0, 0 }, TF = { 12, 20 }, P = { 0, 2 }, L = { 0, 4 },
      cats = 0, range = { 1, 6 }, speed = { 40, 150 } },
    { name = "Flower Park", kinds = "bones,ball,no_flowers,home", B = { 4, 4 }, O = { 1, 1 }, TF = { 12, 22 }, P = { 0, 2 }, L = { 8, 14 },
      cats = 1, range = { 3, 5 }, speed = { 80, 100 }, opposite = true },
    { name = "Busy Garden", kinds = "bones,ball,no_hit,home", B = { 5, 5 }, O = { 1, 1 }, TF = { 15, 25 }, P = { 3, 5 }, L = { 0, 6 },
      cats = 3, range = { 2, 6 }, speed = { 90, 130 }, opposite = true },
}

local function inRange(n, r) return n >= r[1] and n <= r[2] end

local function checkStage(i, d, w)
    local p = "stage " .. i .. " "
    if type(d) ~= "table" then check(p .. "is table", false, type(d)); return end
    check(p .. "name", d.name == w.name, d.name)
    local kinds = {}
    for k, m in ipairs(d.missions or {}) do kinds[k] = m.kind end
    check(p .. "missions", table.concat(kinds, ",") == w.kinds, table.concat(kinds, ","))

    local map = d.map or {}
    local shapeOk, why = #map == 10, "rows=" .. #map
    for r, row in ipairs(map) do
        if type(row) ~= "string" or #row ~= 16 then shapeOk, why = false, "row " .. r .. " len " .. tostring(type(row) == "string" and #row) end
    end
    check(p .. "10x16", shapeOk, why)
    if not shapeOk then return end

    local count, pos = {}, {}
    local grid = {}
    for r = 1, 10 do
        grid[r] = {}
        for c = 1, 16 do
            local ch = map[r]:sub(c, c)
            grid[r][c] = ch
            count[ch] = (count[ch] or 0) + 1
            pos[ch] = pos[ch] or {}
            table.insert(pos[ch], { c, r })
            if not ALLOWED[ch] then shapeOk, why = false, "char '" .. ch .. "' at " .. c .. "," .. r end
        end
    end
    check(p .. "allowed chars", shapeOk, why)
    local function n(ch) return count[ch] or 0 end
    check(p .. "one S one H", n("S") == 1 and n("H") == 1, "S=" .. n("S") .. " H=" .. n("H"))
    check(p .. "B count", inRange(n("B"), w.B), n("B"))
    check(p .. "O count", inRange(n("O"), w.O), n("O"))
    check(p .. "T+F count", inRange(n("T") + n("F"), w.TF), n("T") + n("F"))
    check(p .. "P count", inRange(n("P"), w.P), n("P"))
    check(p .. "L count", inRange(n("L"), w.L), n("L"))
    if n("S") ~= 1 or n("H") ~= 1 then return end
    local S, H = pos.S[1], pos.H[1]

    local cats = d.cats or {}
    check(p .. "cat count", #cats == w.cats, #cats)
    for k, c in ipairs(cats) do
        local okc, whyc = true, ""
        if c.axis ~= "x" and c.axis ~= "y" then okc, whyc = false, "axis " .. tostring(c.axis) end
        if type(c.range) ~= "number" or c.range % 1 ~= 0 or not inRange(c.range, w.range) then okc, whyc = false, "range " .. tostring(c.range) end
        if type(c.speed) ~= "number" or not inRange(c.speed, w.speed) then okc, whyc = false, "speed " .. tostring(c.speed) end
        if okc then
            for s = 0, c.range do
                local cc, rr = c.col, c.row
                if c.axis == "x" then cc = cc + s else rr = rr + s end
                local ch = grid[rr] and grid[rr][cc]
                if ch == nil then okc, whyc = false, "path leaves map at " .. tostring(cc) .. "," .. tostring(rr)
                elseif ch == "T" or ch == "F" or ch == "S" then okc, whyc = false, "path hits " .. ch .. " at " .. cc .. "," .. rr end
            end
        end
        check(p .. "cat " .. k, okc, whyc)
    end

    local noFlowers = w.kinds:find("no_flowers") ~= nil
    local seen = { [S[2] * 100 + S[1]] = true }
    local queue, head = { S }, 1
    while queue[head] do
        local c, r = queue[head][1], queue[head][2]; head = head + 1
        for _, dd in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local nc, nr = c + dd[1], r + dd[2]
            local ch = grid[nr] and grid[nr][nc]
            if ch and ch ~= "T" and ch ~= "F" and ch ~= "P" and not (noFlowers and ch == "L") and not seen[nr * 100 + nc] then
                seen[nr * 100 + nc] = true
                queue[#queue + 1] = { nc, nr }
            end
        end
    end
    local unreached = {}
    for _, ch in ipairs({ "B", "O", "H" }) do
        for _, q in ipairs(pos[ch] or {}) do
            if not seen[q[2] * 100 + q[1]] then unreached[#unreached + 1] = ch .. "@" .. q[1] .. "," .. q[2] end
        end
    end
    check(p .. "reachable", #unreached == 0, table.concat(unreached, " "))
    if w.opposite then
        check(p .. "S and H on opposite sides", math.abs(S[1] - H[1]) >= 10 or math.abs(S[2] - H[2]) >= 7,
            "S=" .. S[1] .. "," .. S[2] .. " H=" .. H[1] .. "," .. H[2])
    end
end

function love.load()
    local ok, stages = pcall(require, "stages")
    check("require stages", ok and type(stages) == "table", stages)
    if ok and type(stages) == "table" then
        check("3 stages", #stages == 3, #stages)
        for i, w in ipairs(SPEC) do checkStage(i, stages[i], w) end
    end
    print("STAGECHECK " .. passed .. "/" .. total)
    love.event.quit(passed == total and 0 or 1)
end
