```lua
local WINDOW_W = 800
local WINDOW_H = 600
local SIZE = 50
local SPEED = 300

local player = { x = 375, y = 275 }

local function readInput(isDown)
  local dirX = 0
  local dirY = 0

  local left = isDown("left") and true or false
  local right = isDown("right") and true or false
  if left and not right then
    dirX = -1
  elseif right and not left then
    dirX = 1
  end

  local up = isDown("up") and true or false
  local down = isDown("down") and true or false
  if up and not down then
    dirY = -1
  elseif down and not up then
    dirY = 1
  end

  return dirX, dirY
end

local function updatePlayer(p, dirX, dirY, dt)
  local dx = dirX
  local dy = dirY

  if dx ~= 0 and dy ~= 0 then
    local inv = 1 / math.sqrt(2)
    dx = dx * inv
    dy = dy * inv
  end

  p.x = p.x + SPEED * dt * dx
  p.y = p.y + SPEED * dt * dy

  if p.x < 0 then
    p.x = 0
  elseif p.x > WINDOW_W - SIZE then
    p.x = WINDOW_W - SIZE
  end

  if p.y < 0 then
    p.y = 0
  elseif p.y > WINDOW_H - SIZE then
    p.y = WINDOW_H - SIZE
  end
end

local function runSelfTest()
  local passed = 0
  local total = 0
  local TOL = 0.01

  local function near(a, b)
    return math.abs(a - b) <= TOL
  end

  local function caseMove(name, dirX, dirY, frames, ex, ey)
    total = total + 1
    local p = { x = 375, y = 275 }
    for _ = 1, frames do
      updatePlayer(p, dirX, dirY, 1 / 60)
    end
    if near(p.x, ex) and near(p.y, ey) then
      passed = passed + 1
      print("PASS " .. name)
    else
      print("FAIL " .. name .. " got x=" .. tostring(p.x) .. " y=" .. tostring(p.y))
    end
  end

  local function caseInput(name, downMap, edx, edy)
    total = total + 1
    local function fake(key)
      return downMap[key] == true
    end
    local dx, dy = readInput(fake)
    if dx == edx and dy == edy then
      passed = passed + 1
      print("PASS " .. name)
    else
      print("FAIL " .. name .. " got x=" .. tostring(dx) .. " y=" .. tostring(dy))
    end
  end

  caseMove("no input", 0, 0, 60, 375, 275)
  caseMove("right 1s", 1, 0, 60, 675, 275)
  caseMove("left clamps", -1, 0, 300, 0, 275)
  caseMove("right clamps", 1, 0, 300, 750, 275)
  caseMove("up clamps", 0, -1, 300, 375, 0)
  caseMove("down clamps", 0, 1, 300, 375, 550)
  caseMove("diagonal 1s", 1, 1, 60, 375 + 300 / math.sqrt(2), 275 + 300 / math.sqrt(2))

  caseInput("readInput left+right", { left = true, right = true }, 0, 0)
  caseInput("readInput up", { up = true }, 0, -1)

  print("SELFTEST " .. passed .. "/" .. total)

  if passed == total then
    love.event.quit(0)
  else
    love.event.quit(1)
  end
end

function love.load(args)
  args = args or {}
  for i = 1, #args do
    if args[i] == "--selftest" then
      runSelfTest()
      return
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
  love.graphics.print(
    string.format("x=%d y=%d",
      math.floor(player.x + 0.5), math.floor(player.y + 0.5)),
    10, 10)
  love.graphics.print("Arrow keys: move   Esc: quit", 10, 30)
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  end
end
```