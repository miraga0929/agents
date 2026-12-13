-- puppy-garden self test (written by Claude from game_plan.md 5.7). Not written by Qwen4.
-- main.lua calls require("selftest").run() when started with --selftest.
-- run(opts): opts.skip = { [caseNumber] = true } skips cases (used by work-folder harnesses).
local M = {}

local EPS = 0.01

local TEST_MAP = {
    "S.T............H",
    "................",
    ".B.O.L.P........",
    "................",
    ".B..............",
    "................",
    "................",
    "................",
    "................",
    "................",
}

local function copyList(t)
    local r = {}
    for i, v in ipairs(t) do r[i] = v end
    return r
end

local function makeDef(over)
    local def = {
        name = "Test",
        map = copyList(TEST_MAP),
        cats = {},
        missions = { { kind = "bones" }, { kind = "ball" }, { kind = "no_flowers" }, { kind = "home" } },
    }
    for k, v in pairs(over or {}) do def[k] = v end
    return def
end

local function near(a, b)
    return type(a) == "number" and math.abs(a - b) <= EPS
end

local function countChar(map, ch)
    local n = 0
    for _, row in ipairs(map) do
        for i = 1, #row do
            if row:sub(i, i) == ch then n = n + 1 end
        end
    end
    return n
end

local function kindsOf(missions)
    local k = {}
    for i, m in ipairs(missions) do k[i] = m.kind end
    return table.concat(k, ",")
end

local function moveFrames(world, s, dx, dy, n)
    for _ = 1, n do world.moveDog(s, dx, dy, 1 / 60) end
end

function M.run(opts)
    opts = opts or {}
    local skip = opts.skip or {}
    local passed, total = 0, 0

    -- world is loaded only if a world case will run (the art harness runs case 20 alone)
    local world
    local needWorld = false
    for n = 1, 19 do if not skip[n] then needWorld = true end end
    if needWorld then
        local okW, w = pcall(require, "world")
        if not okW then
            print("FAIL require world got " .. tostring(w))
            print("SELFTEST 0/1")
            love.event.quit(1)
            return
        end
        world = w
    end

    local cases = {}
    local function case(n, name, fn) cases[#cases + 1] = { n = n, name = name, fn = fn } end

    -- each fn returns ok, detail
    case(1, "newStage start", function()
        local s = world.newStage(makeDef())
        local st = {}
        for i, m in ipairs(s.missions) do st[i] = m.status end
        local sts = table.concat(st, ",")
        local ok = s.dog.x == 0 and s.dog.y == 0 and s.startX == 0 and s.startY == 0
            and s.hearts == 3 and s.result == "play" and s.bonesTotal == 2 and s.bonesGot == 0
            and s.dog.facing == "down" and sts == "todo,todo,done,todo"
        return ok, string.format("dog=%s,%s hearts=%s result=%s bonesTotal=%s missions=%s",
            tostring(s.dog.x), tostring(s.dog.y), tostring(s.hearts), tostring(s.result), tostring(s.bonesTotal), sts)
    end)

    case(2, "move free", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 0, 300
        moveFrames(world, s, 1, 0, 30)
        return near(s.dog.x, 100) and near(s.dog.y, 300), string.format("x=%.2f y=%.2f", s.dog.x, s.dog.y)
    end)

    case(3, "move diagonal", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 200, 300
        moveFrames(world, s, 1, 1, 30)
        local d = 100 / math.sqrt(2)
        return near(s.dog.x, 200 + d) and near(s.dog.y, 300 + d), string.format("x=%.2f y=%.2f", s.dog.x, s.dog.y)
    end)

    case(4, "tree blocks", function()
        local s = world.newStage(makeDef())
        moveFrames(world, s, 1, 0, 120)
        local right = s.dog.x + 8 + 34
        return right <= 100 + EPS and s.dog.x > 50 and near(s.dog.y, 0), string.format("x=%.2f y=%.2f", s.dog.x, s.dog.y)
    end)

    case(5, "map edge blocks", function()
        local s = world.newStage(makeDef())
        moveFrames(world, s, -1, -1, 60)
        return s.dog.x + 8 >= -EPS and s.dog.y + 12 >= -EPS, string.format("x=%.2f y=%.2f", s.dog.x, s.dog.y)
    end)

    case(6, "bone pickup", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 50, 100
        world.checkTile(s)
        return s.bonesGot == 1 and s.map[3][2] == ".", "bonesGot=" .. tostring(s.bonesGot) .. " tile=" .. tostring(s.map[3][2])
    end)

    case(7, "ball pickup", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 150, 100
        world.checkTile(s)
        return s.ballGot == true and s.map[3][4] == ".", "ballGot=" .. tostring(s.ballGot) .. " tile=" .. tostring(s.map[3][4])
    end)

    case(8, "flower step", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 250, 100
        world.checkTile(s)
        world.updateMissions(s)
        return s.flowersStepped == true and s.missions[3].status == "failed",
            "flowersStepped=" .. tostring(s.flowersStepped) .. " status=" .. tostring(s.missions[3].status)
    end)

    case(9, "puddle hurts", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 350, 100
        world.checkTile(s)
        local ok = s.hearts == 2 and s.hits == 1 and s.dog.x == 0 and s.dog.y == 0 and near(s.invuln, 1)
        return ok, string.format("hearts=%s hits=%s dog=%s,%s invuln=%s",
            tostring(s.hearts), tostring(s.hits), tostring(s.dog.x), tostring(s.dog.y), tostring(s.invuln))
    end)

    case(10, "invuln protects", function()
        local s = world.newStage(makeDef())
        world.hurt(s)
        world.hurt(s)
        return s.hearts == 2 and s.hits == 1, "hearts=" .. tostring(s.hearts) .. " hits=" .. tostring(s.hits)
    end)

    local CAT = { col = 10, row = 6, axis = "x", range = 2, speed = 100 }

    case(11, "cat bounces", function()
        local s = world.newStage(makeDef({ cats = { CAT } }))
        local c = s.cats[1]
        local startOk = near(c.x, 450) and near(c.y, 250) and near(c.minPos, 450) and near(c.maxPos, 550)
        for _ = 1, 3 do world.updateCats(s, 0.5) end
        return startOk and near(c.x, 500) and near(c.y, 250) and c.dir == -1,
            string.format("x=%.2f y=%.2f dir=%s min=%s max=%s", c.x, c.y, tostring(c.dir), tostring(c.minPos), tostring(c.maxPos))
    end)

    case(12, "cat hurts", function()
        local s = world.newStage(makeDef({ cats = { CAT } }))
        s.dog.x, s.dog.y = s.cats[1].x, s.cats[1].y
        world.checkCats(s)
        return s.hearts == 2, "hearts=" .. tostring(s.hearts)
    end)

    case(13, "out of hearts", function()
        local s = world.newStage(makeDef())
        world.hurt(s); s.invuln = 0
        world.hurt(s); s.invuln = 0
        world.hurt(s)
        return s.hearts == 0 and s.result == "fail" and s.message == "Out of hearts! Press R to retry",
            "hearts=" .. tostring(s.hearts) .. " result=" .. tostring(s.result) .. " message=" .. tostring(s.message)
    end)

    case(14, "home not yet", function()
        local s = world.newStage(makeDef())
        s.dog.x, s.dog.y = 750, 0
        world.checkTile(s)
        return s.result == "play" and s.message == "Not yet! Check your missions" and near(s.messageTime, 2),
            "result=" .. tostring(s.result) .. " message=" .. tostring(s.message) .. " time=" .. tostring(s.messageTime)
    end)

    case(15, "home clear", function()
        local s = world.newStage(makeDef())
        s.bonesGot, s.ballGot = 2, true
        s.dog.x, s.dog.y = 750, 0
        world.checkTile(s)
        return s.result == "clear" and s.missions[4].status == "done" and s.message == "Stage clear! Press Enter",
            "result=" .. tostring(s.result) .. " home=" .. tostring(s.missions[4].status) .. " message=" .. tostring(s.message)
    end)

    case(16, "home failed", function()
        local s = world.newStage(makeDef())
        s.bonesGot, s.ballGot, s.flowersStepped = 2, true, true
        s.dog.x, s.dog.y = 750, 0
        world.checkTile(s)
        return s.result == "fail" and s.message == "Mission failed! Press R to retry",
            "result=" .. tostring(s.result) .. " message=" .. tostring(s.message)
    end)

    case(17, "mission text", function()
        local s = world.newStage(makeDef())
        s.bonesGot = 1
        local got = {
            world.missionText(s, { kind = "bones" }),
            world.missionText(s, { kind = "ball" }),
            world.missionText(s, { kind = "no_flowers" }),
            world.missionText(s, { kind = "no_hit" }),
            world.missionText(s, { kind = "home" }),
        }
        local want = { "Collect bones 1/2", "Find the ball", "Don't step on flowers", "Don't get hurt", "Go home" }
        for i = 1, 5 do
            if got[i] ~= want[i] then return false, tostring(got[i]) end
        end
        return true
    end)

    case(18, "stages valid", function()
        local okS, stages = pcall(require, "stages")
        if not okS then return false, stages end
        if type(stages) ~= "table" or #stages ~= 3 then return false, "count=" .. tostring(type(stages) == "table" and #stages) end
        local want = {
            { name = "Backyard", kinds = "bones,home", B = 3, O = 0, cats = 0 },
            { name = "Flower Park", kinds = "bones,ball,no_flowers,home", B = 4, O = 1, cats = 1 },
            { name = "Busy Garden", kinds = "bones,ball,no_hit,home", B = 5, O = 1, cats = 3 },
        }
        for i, w in ipairs(want) do
            local d = stages[i]
            local ok, why = world.validateStage(d)
            if not ok then return false, "stage " .. i .. ": " .. tostring(why) end
            if d.name ~= w.name then return false, "stage " .. i .. " name=" .. tostring(d.name) end
            if kindsOf(d.missions) ~= w.kinds then return false, "stage " .. i .. " missions=" .. kindsOf(d.missions) end
            if countChar(d.map, "B") ~= w.B then return false, "stage " .. i .. " B=" .. countChar(d.map, "B") end
            if countChar(d.map, "O") ~= w.O then return false, "stage " .. i .. " O=" .. countChar(d.map, "O") end
            if #d.cats ~= w.cats then return false, "stage " .. i .. " cats=" .. #d.cats end
        end
        return true
    end)

    case(19, "validate rejects", function()
        if not world.validateStage(makeDef()) then
            local _, why = world.validateStage(makeDef())
            return false, "good test map rejected: " .. tostring(why)
        end
        local bad = {}
        local m1 = copyList(TEST_MAP); m1[1] = "S.T...........H"            -- 15 chars
        bad[#bad + 1] = { "short row", makeDef({ map = m1 }) }
        local m2 = copyList(TEST_MAP); m2[2] = "S..............."           -- two S
        bad[#bad + 1] = { "two S", makeDef({ map = m2 }) }
        bad[#bad + 1] = { "no home", makeDef({ missions = { { kind = "bones" }, { kind = "ball" }, { kind = "no_flowers" } } }) }
        local m4 = copyList(TEST_MAP)
        m4[9] = ".............FFF"
        m4[10] = ".............FB."                                         -- enclosed bone
        bad[#bad + 1] = { "unreachable bone", makeDef({ map = m4 }) }
        for _, b in ipairs(bad) do
            local ok = world.validateStage(b[2])
            if ok then return false, b[1] .. " accepted" end
        end
        return true
    end)

    case(20, "art draws", function()
        local okA, art = pcall(require, "art")
        if not okA then return false, art end
        love.graphics.setColor(0.5, 0, 0, 0.5)
        love.graphics.setLineWidth(5)
        local calls = {}
        for ch in ("..STFPLBOH"):gmatch(".") do calls[#calls + 1] = { "drawTile " .. ch, art.drawTile, ch, 0, 0, 1, 1 } end
        calls[#calls + 1] = { "drawTile odd", art.drawTile, "T", 50, 50, 2, 1 }
        calls[#calls + 1] = { "drawCat 1", art.drawCat, 0, 0, 1 }
        calls[#calls + 1] = { "drawCat 2", art.drawCat, 0, 0, 2 }
        calls[#calls + 1] = { "drawHeart true", art.drawHeart, 0, 0, true }
        calls[#calls + 1] = { "drawHeart false", art.drawHeart, 0, 0, false }
        for _, st in ipairs({ "todo", "done", "failed" }) do calls[#calls + 1] = { "drawCheck " .. st, art.drawCheck, 0, 0, st } end
        for _, c in ipairs(calls) do
            local ok, e = pcall(c[2], c[3], c[4], c[5], c[6], c[7])
            if not ok then return false, c[1] .. ": " .. tostring(e) end
        end
        local r, g, b, a = love.graphics.getColor()
        if not (r == 1 and g == 1 and b == 1 and a == 1) then return false, string.format("color %.2f %.2f %.2f %.2f", r, g, b, a) end
        if love.graphics.getLineWidth() ~= 1 then return false, "lineWidth " .. love.graphics.getLineWidth() end
        if pcall(art.drawTile, "X", 0, 0, 1, 1) then return false, "bad tile accepted" end
        if pcall(art.drawCat, 0, 0, 3) then return false, "bad cat frame accepted" end
        if pcall(art.drawCheck, 0, 0, "maybe") then return false, "bad status accepted" end
        return true
    end)

    for _, c in ipairs(cases) do
        if not skip[c.n] then
            total = total + 1
            local okCall, ok, detail = pcall(c.fn)
            if okCall and ok then
                passed = passed + 1
                print("PASS " .. c.name)
            elseif not okCall then
                print("FAIL " .. c.name .. " got error: " .. tostring(ok))
            else
                print("FAIL " .. c.name .. " got " .. tostring(detail))
            end
        end
    end
    print("SELFTEST " .. passed .. "/" .. total)
    love.event.quit(passed == total and 0 or 1)
end

return M
