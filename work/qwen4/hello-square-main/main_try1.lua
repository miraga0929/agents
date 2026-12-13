```lua
local WINDOW_W = 800
local WINDOW_H = 600
local SIZE = 50
local SPEED = 300

local player = { x = 375, y = 275 }

local function readInput(isDown)
  local left = isDown("left")
  local right = isDown("right")
  local up = isDown("up")
  local down = isDown("down")

  local dirX = 0
  local dirY = 0

  if left and not right then
    dirX = -1
  elseif right and not left then
    dirX = 1
  end

  if up and not down then
    dirY = -1
  elseif down and not up then
    dirY = 1
  end

  return dirX, dirY
end

local function updatePlayer(p, dirX, dirY, dt)
  local step = SPEED * dt
  if dirX ~= 0 and dirY ~= 0 then
    local k = 1 / math.sqrt(2)
    dirX = dirX * k
    dirY = dirY * k
  end

  p.x = p.x + dirX * step
  p.y = p.y + dirY * step

  local maxX = WINDOW_W - SIZE
  local maxY = WINDOW_H - SIZE
  if p.x < 0 then
    p.x = 0
  elseif p.x > maxX then
    p.x = maxX
  end
  if p.y < 0 then
    p.y = 0
  elseif p.y > maxY then
    p.y = maxY
  end
end

local function runSelfTest()
  local passed = 0
  local total = 0
  local TOL = 0.01

  local function runFrames(p, dirX, dirY, frames)
    for _ = 1, frames do
      updatePlayer(p, dirX, dirY, 1 / 60)
    end
  end

  local function checkPos(name, p, ex, ey)
    total = total + 1
    if math.abs(p.x - ex) <= TOL and math.abs(p.y - ey) <= TOL then
      passed = passed + 1
      print("PASS " .. name)
    else
      print(string.format("FAIL %s got x=%.2f y=%.2f", name, p.x, p.y))
    end
  end

  local function checkDir(name, dirX, dirY, exX, exY)
    total = total + 1
    if dirX == exX and dirY == exY then
      passed = passed + 1
      print("PASS " .. name)
    else
      print(string.format("FAIL %s got dirX=%d dirY=%d", name, dirX, dirY))
    end
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, 0, 0, 60)
    checkPos("no input", p, 375, 275)
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, 1, 0, 60)
    checkPos("right 1s", p, 675, 275)
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, -1, 0, 300)
    checkPos("left clamps", p, 0, 275)
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, 1, 0, 300)
    checkPos("right clamps", p, 750, 275)
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, 0, -1, 300)
    checkPos("up clamps", p, 375, 0)
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, 0, 1, 300)
    checkPos("down clamps", p, 375, 550)
  end

  do
    local p = { x = 375, y = 275 }
    runFrames(p, 1, 1, 60)
    checkPos("diagonal 1s", p, 375 + 300 / math.sqrt(2), 275 + 300 / math.sqrt(2))
  end

  do
    local fake = function(key)
      return key == "left" or key == "right"
    end
    local dx, dy = readInput(fake)
    checkDir("readInput left+right", dx, dy, 0, 0)
  end

  do
    local fake = function(key)
      return key == "up"
    end
    local dx, dy = readInput(fake)
    checkDir("readInput up", dx, dy, 0, -1)
  end

  print("SELFTEST " .. passed .. "/" .. total)
  if passed == total then
    love.event.quit(0)
  else
    love.event.quit(1)
  end
end

function love.load(args)
  if args then
    for _, arg in ipairs(args) do
      if arg == "--selftest" then
        runSelfTest()
      end
    end
  end
end

function love.update(dt)
  local dx, dy = readInput(love.keyboard.isDown)
  updatePlayer(player, dx, dy, dt)
end

function love.draw()
  love.graphics.setColor(0.1, 0.1, 0.15)
  love.graphics.rectangle("fill", 0, 0, WINDOW_W, WINDOW_H)

  love.graphics.setColor(0.3, 0.8, 1.0)
  love.graphics.rectangle("fill", player.x, player.y, SIZE, SIZE)

  love.graphics.setColor(1, 1, 1)
  love.graphics.print(string.format("x=%.1f y=%.1f", player.x, player.y), 10, 10)
  love.graphics.print("Arrows/WASD: move   ESC: quit", 10, 30)
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  end
end
```