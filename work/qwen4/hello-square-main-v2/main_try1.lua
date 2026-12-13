```lua
local WINDOW_W = 800
local WINDOW_H = 600
local SIZE = 50
local SPEED = 300
local FRAME_TIME = 0.15

local dog = require("dog")

local player = { x = 375, y = 275, facing = "down", walking = false, animTime = 0, frame = 1 }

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
    step = step * (1 / math.sqrt(2))
  end

  p.x = p.x + dirX * step
  p.y = p.y + dirY * step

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

local function facingFor(dirX, dirY, current)
  if dirX < 0 then
    return "left"
  elseif dirX > 0 then
    return "right"
  end

  if dirY < 0 then
    return "up"
  elseif dirY > 0 then
    return "down"
  end

  return current
end

local function updateAnim(p, dirX, dirY, dt)
  p.facing = facingFor(dirX, dirY, p.facing)

  if dirX ~= 0 or dirY ~= 0 then
    p.walking = true
    p.animTime = p.animTime + dt
    p.frame = math.floor(p.animTime / FRAME_TIME) % 2 + 1
  else
    p.walking = false
    p.animTime = 0
    p.frame = 1
  end
end

local function runSelfTest()
  local passCount = 0
  local totalCount = 0

  local function near(a, b)
    return math.abs(a - b) <= 0.01
  end

  local function report(name, ok, got)
    totalCount = totalCount + 1
    if ok then
      passCount = passCount + 1
      print("PASS " .. name)
    else
      print("FAIL " .. name .. " got " .. tostring(got))
    end
  end

  local function moveCase(name, dirX, dirY, frames, expectX, expectY)
    local p = { x = 375, y = 275 }
    for _ = 1, frames do
      updatePlayer(p, dirX, dirY, 1 / 60)
    end
    local ok = near(p.x, expectX) and near(p.y, expectY)
    report(name, ok, string.format("x=%.2f y=%.2f", p.x, p.y))
  end

  moveCase("no input", 0, 0, 60, 375, 275)
  moveCase("right 1s", 1, 0, 60, 675, 275)
  moveCase("left clamps", -1, 0, 300, 0, 275)
  moveCase("right clamps", 1, 0, 300, 750, 275)
  moveCase("up clamps", 0, -1, 300, 375, 0)
  moveCase("down clamps", 0, 1, 300, 375, 550)

  local d = 300 / math.sqrt(2)
  moveCase("diagonal 1s", 1, 1, 60, 375 + d, 275 + d)

  do
    local fakeIsDown = function(key)
      return key == "left" or key == "right"
    end
    local dx, dy = readInput(fakeIsDown)
    report("readInput left+right", dx == 0 and dy == 0,
      string.format("dirX=%d dirY=%d", dx, dy))
  end

  do
    local fakeIsDown = function(key)
      return key == "up"
    end
    local dx, dy = readInput(fakeIsDown)
    report("readInput up", dx == 0 and dy == -1,
      string.format("dirX=%d dirY=%d", dx, dy))
  end

  local facingCases = {
    { "facing right", facingFor(1, 0, "down"), "right" },
    { "facing diagonal", facingFor(-1, 1, "up"), "left" },
    { "facing up", facingFor(0, -1, "left"), "up" },
    { "facing keep", facingFor(0, 0, "left"), "left" },
  }
  for i = 1, #facingCases do
    local c = facingCases[i]
    report(c[1], c[2] == c[3], tostring(c[2]))
  end

  local p = { x = 375, y = 275, facing = "down", walking = false, animTime = 0, frame = 1 }
  updateAnim(p, 1, 0, 0.1)
  local firstFrame = p.frame
  updateAnim(p, 1, 0, 0.1)
  local walkOk = firstFrame == 1 and p.frame == 2 and p.walking == true and p.facing == "right"
  local walkGot = string.format("first frame=%d frame=%d walking=%s facing=%s",
    firstFrame, p.frame, tostring(p.walking), tostring(p.facing))
  report("anim walk", walkOk, walkGot)

  updateAnim(p, 0, 0, 0.1)
  local stopOk = p.walking == false and p.frame == 1 and near(p.animTime, 0) and p.facing == "right"
  local stopGot = string.format("walking=%s frame=%d animTime=%.2f facing=%s",
    tostring(p.walking), p.frame, p.animTime, tostring(p.facing))
  report("anim stop", stopOk, stopGot)

  do
    local poses = { "up", "down", "left", "right" }
    local allOk = true
    local failInfo = ""
    for i = 1, 4 do
      for f = 1, 2 do
        local ok, err = pcall(dog.draw, 100, 100, poses[i], f)
        if not ok then
          allOk = false
          failInfo = failInfo .. tostring(err) .. " "
        end
      end
    end
    local r, g, b, a = love.graphics.getColor()
    local colorOk = near(r, 1) and near(g, 1) and near(b, 1) and near(a, 1)
    local got = failInfo .. string.format("color=(%s, %s, %s, %s)",
      tostring(r), tostring(g), tostring(b), tostring(a))
    report("dog draws all poses", allOk and colorOk, got)
  end

  do
    local ok = pcall(dog.draw, 0, 0, "north", 1)
    report("dog rejects bad facing", not ok, tostring(ok))
  end

  print(string.format("SELFTEST %d/%d", passCount, totalCount))
  if passCount == totalCount then
    love.event.quit(0)
  else
    love.event.quit(1)
  end
end

function love.load(args)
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
  updateAnim(player, dx, dy, dt)
end

function love.draw()
  love.graphics.clear(0.1, 0.1, 0.15)
  dog.draw(player.x, player.y, player.facing, player.frame)
  love.graphics.setColor(1, 1, 1)
  love.graphics.print(string.format("x=%d y=%d facing=%s",
    math.floor(player.x + 0.5), math.floor(player.y + 0.5), player.facing), 10, 10)
  love.graphics.print("Arrow keys: move   Esc: quit", 10, 30)
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  end
end
```