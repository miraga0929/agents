-- art.lua test harness (written by Claude). Not a game file.
--   lovec.exe <this folder>          -> global check + selftest case 20, exit 0 if all pass
--   lovec.exe <this folder> --shot   -> saves a 3x sheet of every drawing to <save dir>/art.png and exits
local shotMode, shotTaken, frames = false, false, 0
local art

function love.load(args)
    for _, a in ipairs(args or {}) do
        if a == "--shot" then shotMode = true end
    end
    local before = {}
    for k in pairs(_G) do before[k] = true end
    local ok, mod = pcall(require, "art")
    if not ok then
        print("FAIL require art got " .. tostring(mod))
        love.event.quit(1)
        return
    end
    art = mod
    local added = {}
    for k in pairs(_G) do
        if not before[k] then added[#added + 1] = tostring(k) end
    end
    if #added > 0 then print("FAIL no new globals got " .. table.concat(added, ",")) else print("PASS no new globals") end
    if shotMode then return end
    local skip = {}
    for n = 1, 19 do skip[n] = true end
    require("selftest").run({ skip = skip })
end

function love.update()
    if shotMode and shotTaken then
        frames = frames + 1
        if frames >= 5 then
            print("SHOT " .. love.filesystem.getSaveDirectory() .. "/art.png")
            love.event.quit(0)
        end
    end
end

local function cell(i, label, fn)
    local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
    local ox, oy = 10 + col * 160, 25 + row * 195
    love.graphics.setColor(0.35, 0.35, 0.45)
    love.graphics.rectangle("line", ox - 1, oy - 1, 152, 152)
    love.graphics.push()
    love.graphics.translate(ox, oy)
    love.graphics.scale(3, 3)
    fn()
    love.graphics.pop()
    love.graphics.setColor(1, 1, 1)
    love.graphics.print(label, ox, oy - 16)
end

function love.draw()
    if not shotMode or not art then return end
    love.graphics.clear(0.1, 0.1, 0.15)
    local items = {}
    for ch in ("STFPLBOH"):gmatch(".") do
        items[#items + 1] = { "tile " .. ch, function() art.drawTile(ch, 0, 0, 1, 1) end }
    end
    items[#items + 1] = { "tile . (odd)", function() art.drawTile(".", 0, 0, 2, 1) end }
    items[#items + 1] = { "cat 1 (on grass)", function() art.drawTile(".", 0, 0, 1, 1); art.drawCat(0, 0, 1) end }
    items[#items + 1] = { "cat 2 (on grass)", function() art.drawTile(".", 0, 0, 1, 1); art.drawCat(0, 0, 2) end }
    items[#items + 1] = { "hearts", function() art.drawHeart(2, 2, true); art.drawHeart(26, 2, false) end }
    items[#items + 1] = { "checks", function() art.drawCheck(2, 2, "todo"); art.drawCheck(2, 22, "done"); art.drawCheck(26, 22, "failed") end }
    for i, it in ipairs(items) do cell(i, it[1], it[2]) end
    if not shotTaken then
        love.graphics.captureScreenshot("art.png")
        shotTaken = true
    end
end
