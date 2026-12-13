```lua
-- dog.lua : 강아지 그리기 모듈 (Love2D 11.5 / Lua 5.1)

local dog = {}

-- 색 상수
local FUR   = { 0.85, 0.6, 0.35 }  -- 몸, 머리, 다리
local DARK  = { 0.55, 0.35, 0.2 }  -- 귀, 꼬리
local LIGHT = { 0.95, 0.85, 0.7 }  -- 주둥이
local BLACK = { 0.1, 0.1, 0.1 }    -- 눈, 코

-- 기본 도형 (모두 "fill")
local function ellipse(cx, cy, rx, ry)
    love.graphics.ellipse("fill", cx, cy, rx, ry)
end

local function circle(cx, cy, r)
    love.graphics.ellipse("fill", cx, cy, r, r)
end

local function rect(x, y, w, h)
    love.graphics.rectangle("fill", x, y, w, h)
end

-- 옆모습 : 오른쪽을 보는 모습 (50x50 상자 안 좌표)
local function drawSide(frame)
    -- 1. 꼬리
    love.graphics.setColor(unpack(DARK))
    love.graphics.setLineWidth(3)
    love.graphics.line(6, 26, 1, 16)

    -- 2. 다리 4개
    love.graphics.setColor(unpack(FUR))
    local xs
    if frame == 1 then
        xs = { 11, 17, 27, 33 }
    else
        xs = { 9, 19, 25, 35 }
    end
    for i = 1, 4 do
        rect(xs[i], 36, 4, 10)
    end

    -- 3. 몸
    love.graphics.setColor(unpack(FUR))
    ellipse(22, 30, 16, 10)

    -- 4. 머리
    love.graphics.setColor(unpack(FUR))
    circle(38, 20, 9)

    -- 5. 주둥이
    love.graphics.setColor(unpack(LIGHT))
    ellipse(44, 23, 5, 4)

    -- 6. 귀
    love.graphics.setColor(unpack(DARK))
    ellipse(34, 18, 4, 7)

    -- 7. 눈
    love.graphics.setColor(unpack(BLACK))
    circle(41, 18, 1.5)

    -- 8. 코
    love.graphics.setColor(unpack(BLACK))
    circle(48, 22, 2)
end

-- 앞모습 : 아래(화면 쪽)를 보는 모습
local function drawFront(frame)
    -- 1. 다리 2개
    love.graphics.setColor(unpack(FUR))
    if frame == 1 then
        rect(16, 38, 5, 9)
        rect(29, 38, 5, 9)
    else
        rect(16, 35, 5, 9)
        rect(29, 38, 5, 9)
    end

    -- 2. 몸
    love.graphics.setColor(unpack(FUR))
    ellipse(25, 33, 13, 11)

    -- 3. 귀 2개
    love.graphics.setColor(unpack(DARK))
    ellipse(13, 18, 4, 8)
    ellipse(37, 18, 4, 8)

    -- 4. 머리
    love.graphics.setColor(unpack(FUR))
    circle(25, 18, 11)

    -- 5. 주둥이
    love.graphics.setColor(unpack(LIGHT))
    ellipse(25, 23, 5, 4)

    -- 6. 눈 2개
    love.graphics.setColor(unpack(BLACK))
    circle(21, 16, 1.8)
    circle(29, 16, 1.8)

    -- 7. 코
    love.graphics.setColor(unpack(BLACK))
    circle(25, 21, 2.2)
end

-- 뒷모습 : 위(화면 안쪽)를 보는 모습
local function drawBack(frame)
    -- 1. 다리 2개
    love.graphics.setColor(unpack(FUR))
    if frame == 1 then
        rect(16, 38, 5, 9)
        rect(29, 38, 5, 9)
    else
        rect(16, 35, 5, 9)
        rect(29, 38, 5, 9)
    end

    -- 2. 몸
    love.graphics.setColor(unpack(FUR))
    ellipse(25, 33, 13, 11)

    -- 3. 귀 2개
    love.graphics.setColor(unpack(DARK))
    ellipse(13, 18, 4, 8)
    ellipse(37, 18, 4, 8)

    -- 4. 머리 (얼굴 없음)
    love.graphics.setColor(unpack(FUR))
    circle(25, 18, 11)

    -- 5. 꼬리
    love.graphics.setColor(unpack(DARK))
    ellipse(25, 37, 2.5, 6)
end

function dog.draw(x, y, facing, frame)
    if facing ~= "up" and facing ~= "down" and facing ~= "left" and facing ~= "right" then
        error("unknown facing: " .. tostring(facing))
    end
    if frame ~= 1 and frame ~= 2 then
        error("bad frame: " .. tostring(frame))
    end

    love.graphics.push()
    if facing == "right" then
        love.graphics.translate(x, y)
        drawSide(frame)
    elseif facing == "left" then
        love.graphics.translate(x + 50, y)
        love.graphics.scale(-1, 1)
        drawSide(frame)
    elseif facing == "down" then
        love.graphics.translate(x, y)
        drawFront(frame)
    else -- "up"
        love.graphics.translate(x, y)
        drawBack(frame)
    end
    love.graphics.pop()

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

return dog
```