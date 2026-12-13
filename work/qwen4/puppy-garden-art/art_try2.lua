```lua
local M = {}

local TILE = 50

local GRASS1 = {0.45, 0.75, 0.35}
local GRASS2 = {0.41, 0.70, 0.32}
local TRUNK = {0.45, 0.30, 0.15}
local LEAF = {0.20, 0.55, 0.25}
local LEAF_LIGHT = {0.30, 0.66, 0.30}
local FENCE = {0.85, 0.68, 0.45}
local FENCE_DARK = {0.62, 0.46, 0.30}
local WATER = {0.35, 0.55, 0.85}
local WATER_LIGHT = {0.65, 0.82, 1.00}
local STEM = {0.20, 0.50, 0.20}
local PETAL = {1.00, 0.55, 0.72}
local PETAL_CENTER = {1.00, 0.90, 0.30}
local BONE = {0.97, 0.95, 0.88}
local BALL = {0.95, 0.30, 0.30}
local WHITE = {1, 1, 1}
local WALL = {0.95, 0.85, 0.60}
local ROOF = {0.80, 0.30, 0.25}
local DOOR = {0.50, 0.30, 0.20}
local CAT = {0.55, 0.55, 0.60}
local CAT_DARK = {0.35, 0.35, 0.40}
local CAT_EYE = {0.90, 0.85, 0.20}
local HEART = {0.95, 0.25, 0.35}
local HEART_EMPTY = {0.40, 0.40, 0.45}
local CHECK_OK = {0.30, 0.90, 0.40}
local CHECK_BAD = {0.95, 0.30, 0.30}

local function setColor(c)
    love.graphics.setColor(c[1], c[2], c[3])
end

local function circle(cx, cy, r)
    love.graphics.circle("fill", cx, cy, r)
end

local function ellipse(cx, cy, rx, ry)
    love.graphics.ellipse("fill", cx, cy, rx, ry)
end

local function rectangle(x, y, w, h)
    love.graphics.rectangle("fill", x, y, w, h)
end

local function polygon(...)
    love.graphics.polygon("fill", ...)
end

function M.drawTile(ch, x, y, c, r)
    if ch ~= "." and ch ~= "S" and ch ~= "T" and ch ~= "F" and ch ~= "P"
            and ch ~= "L" and ch ~= "B" and ch ~= "O" and ch ~= "H" then
        error("unknown tile: " .. tostring(ch))
    end

    love.graphics.push()
    love.graphics.translate(x, y)

    if (c + r) % 2 == 0 then
        setColor(GRASS1)
    else
        setColor(GRASS2)
    end
    rectangle(0, 0, 50, 50)

    if ch == "T" then
        setColor(TRUNK)
        rectangle(21, 30, 8, 16)
        setColor(LEAF)
        circle(25, 22, 16)
        setColor(LEAF_LIGHT)
        circle(19, 17, 6)
    elseif ch == "F" then
        setColor(FENCE_DARK)
        rectangle(0, 18, 50, 5)
        rectangle(0, 32, 50, 5)
        setColor(FENCE)
        rectangle(5, 10, 7, 34)
        rectangle(38, 10, 7, 34)
    elseif ch == "P" then
        setColor(WATER)
        ellipse(25, 27, 21, 14)
        setColor(WATER_LIGHT)
        ellipse(18, 23, 6, 3)
    elseif ch == "L" then
        setColor(STEM)
        love.graphics.setLineWidth(2)
        love.graphics.line(25, 28, 25, 46)
        setColor(PETAL)
        circle(25, 16, 5)
        circle(33, 22, 5)
        circle(30, 31, 5)
        circle(20, 31, 5)
        circle(17, 22, 5)
        setColor(PETAL_CENTER)
        circle(25, 24, 4)
    elseif ch == "B" then
        setColor(BONE)
        rectangle(15, 22, 20, 6)
        circle(15, 22, 4)
        circle(15, 28, 4)
        circle(35, 22, 4)
        circle(35, 28, 4)
    elseif ch == "O" then
        setColor(BALL)
        circle(25, 25, 11)
        setColor(WHITE)
        rectangle(15, 23, 20, 4)
    elseif ch == "H" then
        setColor(WALL)
        rectangle(8, 22, 34, 26)
        setColor(ROOF)
        polygon(4, 24, 25, 6, 46, 24)
        setColor(DOOR)
        rectangle(20, 32, 10, 16)
    end

    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

function M.drawCat(x, y, frame)
    if frame ~= 1 and frame ~= 2 then
        error("bad frame: " .. tostring(frame))
    end

    love.graphics.push()
    love.graphics.translate(x, y)

    setColor(CAT_DARK)
    love.graphics.setLineWidth(3)
    if frame == 1 then
        love.graphics.line(36, 36, 46, 22)
    else
        love.graphics.line(36, 36, 47, 32)
    end

    setColor(CAT)
    ellipse(25, 33, 13, 10)

    setColor(CAT_DARK)
    polygon(15, 16, 17, 4, 24, 11)
    polygon(35, 16, 33, 4, 26, 11)

    setColor(CAT)
    circle(25, 20, 10)

    setColor(CAT_EYE)
    circle(21, 19, 2)
    circle(29, 19, 2)

    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

function M.drawHeart(x, y, filled)
    love.graphics.push()
    love.graphics.translate(x, y)

    if filled then
        setColor(HEART)
    else
        setColor(HEART_EMPTY)
    end
    circle(6, 7, 5)
    circle(14, 7, 5)
    polygon(1, 9, 19, 9, 10, 18)

    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

function M.drawCheck(x, y, status)
    if status ~= "todo" and status ~= "done" and status ~= "failed" then
        error("bad status: " .. tostring(status))
    end

    love.graphics.push()
    love.graphics.translate(x, y)

    setColor(WHITE)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", 0, 0, 16, 16)

    if status == "done" then
        setColor(CHECK_OK)
        love.graphics.line(3, 8, 7, 12, 13, 3)
    elseif status == "failed" then
        setColor(CHECK_BAD)
        love.graphics.line(3, 3, 13, 13)
        love.graphics.line(13, 3, 3, 13)
    end

    love.graphics.pop()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

return M
```