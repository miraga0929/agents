```lua
local dog = require("dog")
local art = require("art")
local world = require("world")
local stages = require("stages")
local MAP_Y = 100

local game = { state = "title", stageIndex = 1, s = nil, time = 0 }
local fonts = {}

local function startStage(i)
    game.stageIndex = i
    game.s = world.newStage(stages[i])
    game.state = "play"
end

local function readInput(isDown)
    local dirX, dirY = 0, 0
    if isDown("left") then dirX = -1
    elseif isDown("right") then dirX = 1 end
    if isDown("up") then dirY = -1
    elseif isDown("down") then dirY = 1 end
    return dirX, dirY
end

function love.load(args)
    for _, arg in ipairs(args) do
        if arg == "--selftest" then
            require("selftest").run()
            return
        end
    end
    fonts.small = love.graphics.newFont(16)
    fonts.mid = love.graphics.newFont(22)
    fonts.big = love.graphics.newFont(48)
end

function love.update(dt)
    game.time = game.time + dt
    if game.state == "play" then
        local dx, dy = readInput(love.keyboard.isDown)
        world.update(game.s, dx, dy, dt)
    end
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
    if game.state == "title" then
        if key == "return" or key == "kpenter" then
            startStage(1)
        end
    elseif game.state == "play" then
        if key == "r" then
            startStage(game.stageIndex)
        end
        local s = game.s
        if s.result == "clear" and (key == "return" or key == "kpenter") then
            if game.stageIndex < #stages then
                startStage(game.stageIndex + 1)
            else
                game.state = "end"
            end
        end
    elseif game.state == "end" then
        if key == "return" or key == "kpenter" then
            game.state = "title"
        end
    end
end

function love.draw()
    local s = game.s
    if game.state == "title" then
        love.graphics.clear(0.45, 0.75, 0.35)
        love.graphics.setFont(fonts.big)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Puppy Garden", 0, 150, 800, "center")
        dog.draw(375, 260, "down", math.floor(game.time / 0.4) % 2 + 1)
        love.graphics.setFont(fonts.mid)
        love.graphics.printf("Press Enter to start", 0, 360, 800, "center")
        love.graphics.setFont(fonts.small)
        love.graphics.printf("Arrow keys: move   R: retry   Esc: quit", 0, 410, 800, "center")
    elseif game.state == "play" then
        love.graphics.clear(0, 0, 0)
        for r = 1, 10 do
            for c = 1, 16 do
                art.drawTile(s.map[r][c], (c - 1) * 50, MAP_Y + (r - 1) * 50, c, r)
            end
        end
        for _, cat in ipairs(s.cats) do
            art.drawCat(cat.x, MAP_Y + cat.y, cat.frame)
        end
        if not (s.invuln > 0 and math.floor(s.invuln / 0.1) % 2 == 1) then
            dog.draw(s.dog.x, MAP_Y + s.dog.y, s.dog.facing, s.dog.frame)
        end
        love.graphics.setColor(0.30, 0.22, 0.14)
        love.graphics.rectangle("fill", 0, 0, 800, 100)
        love.graphics.setFont(fonts.mid)
        love.graphics.setColor(1, 1, 1)
        love.graphics.print(string.format("Stage %d: %s", game.stageIndex, s.name), 10, 8)
        for i = 1, 3 do
            art.drawHeart(700 + (i - 1) * 30, 10, i <= s.hearts)
        end
        for i, m in ipairs(s.missions) do
            local mx = 10 + ((i - 1) % 2) * 390
            local my = 42 + math.floor((i - 1) / 2) * 20
            art.drawCheck(mx, my, m.status)
            love.graphics.setFont(fonts.small)
            love.graphics.setColor(1, 1, 1)
            love.graphics.print(world.missionText(s, m), mx + 24, my - 1)
        end
        if s.result ~= "play" or s.messageTime > 0 then
            love.graphics.setColor(0, 0, 0, 0.65)
            love.graphics.rectangle("fill", 150, 320, 500, 60)
            love.graphics.setColor(1, 1, 1)
            love.graphics.setFont(fonts.mid)
            love.graphics.printf(s.message, 150, 337, 500, "center")
        end
    elseif game.state == "end" then
        love.graphics.clear(0.45, 0.75, 0.35)
        love.graphics.setFont(fonts.big)
        love.graphics.printf("All clear!", 0, 150, 800, "center")
        dog.draw(375, 260, "down", math.floor(game.time / 0.2) % 2 + 1)
        love.graphics.setFont(fonts.mid)
        love.graphics.printf("Good dog! Press Enter", 0, 360, 800, "center")
    end
    love.graphics.setColor(1, 1, 1, 1)
end
```