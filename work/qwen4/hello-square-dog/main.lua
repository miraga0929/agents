-- dog.lua test harness (written by Claude). Not a game file.
-- Checks dog.lua against game plan 5.6.
--   lovec.exe <this folder>          -> runs checks, prints PASS/FAIL and DOGTEST n/m, exits 0 if all pass
--   lovec.exe <this folder> --shot   -> runs checks, then saves a 3x pose sheet to <save dir>/poses.png and exits
local passed, total = 0, 0
local shotMode, shotTaken, frames = false, false, 0
local dog

local function check(name, ok, detail)
    total = total + 1
    if ok then
        passed = passed + 1
        print("PASS " .. name)
    else
        print("FAIL " .. name .. " got " .. tostring(detail))
    end
end

local FACINGS = { "up", "down", "left", "right" }

function love.load(args)
    for _, a in ipairs(args or {}) do
        if a == "--shot" then shotMode = true end
    end

    local before = {}
    for k in pairs(_G) do before[k] = true end
    local okReq, mod = pcall(require, "dog")
    check("require dog returns table", okReq and type(mod) == "table", mod)
    if not (okReq and type(mod) == "table") then
        print("DOGTEST " .. passed .. "/" .. total)
        love.event.quit(1)
        return
    end
    dog = mod
    local added = {}
    for k in pairs(_G) do
        if not before[k] then table.insert(added, tostring(k)) end
    end
    check("no new globals", #added == 0, table.concat(added, ","))
    check("dog.draw is function", type(dog.draw) == "function", type(dog.draw))

    love.graphics.setColor(0.5, 0, 0, 0.5)
    love.graphics.setLineWidth(5)
    local allOk, err = true, nil
    for _, f in ipairs(FACINGS) do
        for fr = 1, 2 do
            local ok, e = pcall(dog.draw, 100, 100, f, fr)
            if not ok then allOk, err = false, f .. " " .. fr .. ": " .. tostring(e) end
        end
    end
    check("draws 8 poses", allOk, err)
    local r, g, b, a = love.graphics.getColor()
    check("color reset to white", r == 1 and g == 1 and b == 1 and a == 1,
        string.format("%.2f %.2f %.2f %.2f", r, g, b, a))
    check("line width reset to 1", love.graphics.getLineWidth() == 1, love.graphics.getLineWidth())
    check("rejects bad facing", not pcall(dog.draw, 0, 0, "north", 1), "no error")
    check("rejects bad frame", not pcall(dog.draw, 0, 0, "up", 3), "no error")
    if love.graphics.getStackDepth then
        check("transform stack balanced", love.graphics.getStackDepth() == 0, love.graphics.getStackDepth())
    end

    print("DOGTEST " .. passed .. "/" .. total)
    if not shotMode then love.event.quit(passed == total and 0 or 1) end
end

function love.update(dt)
    if shotMode and shotTaken then
        frames = frames + 1
        if frames >= 5 then
            print("SHOT " .. love.filesystem.getSaveDirectory() .. "/poses.png")
            love.event.quit(passed == total and 0 or 1)
        end
    end
end

function love.draw()
    if not shotMode or not dog then return end
    love.graphics.clear(0.1, 0.1, 0.15)
    for i, f in ipairs(FACINGS) do
        for fr = 1, 2 do
            local ox, oy = 20 + (i - 1) * 195, 40 + (fr - 1) * 270
            love.graphics.setColor(0.35, 0.35, 0.45)
            love.graphics.rectangle("line", ox, oy, 150, 150)
            love.graphics.push()
            love.graphics.translate(ox, oy)
            love.graphics.scale(3, 3)
            dog.draw(0, 0, f, fr)
            love.graphics.pop()
            love.graphics.setColor(1, 1, 1)
            love.graphics.print(f .. "  frame " .. fr, ox, oy - 18)
        end
    end
    if not shotTaken then
        love.graphics.captureScreenshot("poses.png")
        shotTaken = true
    end
end
