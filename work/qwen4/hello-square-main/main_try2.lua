```lua
local WINDOW_W = 800
local WINDOW_H = 600
local SIZE = 50
local SPEED = 300

local player = { x = 375, y = 275 }

local function readInput(isDown)
  local dirX = 0
  local dirY = 0

  local left = isDown("left")
  local right = isDown("right")
  if left and not right then
    dirX = -1
  elseif right and not left then
    dirX = 1
  end

  local up = isDown("up")
  local down = isDown("down")
  if up and not down then
    dirY = -1
  elseif down and not up then
    dirY = 1
  end

  return dirX, dirY
end

local function updatePlayer(p, dirX, dirY, dt)
  local mx = dirX
  local my = dirY
  if dirX ~= 0 and dirY ~= 0 then
    local k = 1 / math.sqrt(2)
    mx = dirX * k
    my = dirY * k
  end

  p.x = p.x + mx * SPEED * dt
  p.y = p.y + my * SPEED * dt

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
  local TOL = 0.01
  local passed = 0
  local total = 0

  local function runMove(name, dirX, dirY, frames, ex, ey)
    total = total + 1
    local p = { x = 375, y = 275 }
    for i = 1, frames do
      updatePlayer(p, dirX, dirY, 1 / 60)
    end
    if math.abs(p.x - ex) <= TOL and math.abs(p.y - ey) <= TOL then
      passed = passed + 1
      print("PASS " .. name)
    else
      print(string.format("FAIL %s got x=%s y=%s", name, tostring(p.x), tostring(p.y)))
    end
  end

  local function runReadInput(name, pressed, edx, edy)
    total = total + 1
    local function isDown(key)
      return pressed[key] == true
    end
    local dx, dy = readInput(isDown)
    if dx == edx and dy == edy then
      passed = passed + 1
      print("PASS " .. name)
    else
      print(string.format("FAIL %s got dirX=%s dirY=%s", name, tostring(dx), tostring(dy)))
    end
  end

  runMove("no input", 0, 0, 60, 375, 275)
  runMove("right 1s", 1, 0, 60, 675, 275)
  runMove("left clamps", -1, 0, 300, 0, 275)
  runMove("right clamps", 1, 0, 300, 750, 275)
  runMove("up clamps", 0, -1, 300, 375, 0)
  runMove("down clamps", 0, 1, 300, 375, 550)
  runMove("diagonal 1s", 1, 1, 60, 375 + 300 / math.sqrt(2), 275 + 300 / math.sqrt(2))
  runReadInput("readInput left+right", { left = true, right = true }, 0, 0)
  runReadInput("readInput up", { up = true }, 0, -1)

  print(string.format("SELFTEST %d/%d", passed, total))
  if passed == total then
    love.event.quit(0)
  else
    love.event.quit(1)
  end
end

function love.load(args)
  if args then
    for i = 1, #args do
      if args[i] == "--selftest" then
        runSelfTest()
        return
      end
    end
  end
end

function love.update(dt)
  local dx, dy = readInput(love.keyboard.isDown)
  updatePlayer(player, dx, dy, dt)
end

function love.draw()
  love.graphics.clear(0.1, 0.1, 0.15)

  love.graphics.setColor(0.3, 0.8, 1.0)
  love.graphics.rectangle("fill", player.x, player.y, SIZE, SIZE)

  love.graphics.setColor(1, 1, 1)
  love.graphics.print(string.format("x=%d y=%d", math.floor(player.x + 0.5), math.floor(player.y + 0.5)), 10, 10)
  love.graphics.print("Arrow keys: move   Esc: quit", 10, 30)
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  end
end
```