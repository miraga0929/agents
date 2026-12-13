```lua
local M = {}

local TILE = 50
local COLS = 16
local ROWS = 10
local SPEED = 200
local FRAME_TIME = 0.15
local CAT_FRAME_TIME = 0.3
local MAX_HEARTS = 3
local INVULN_TIME = 1.0
local HB_X = 8
local HB_Y = 12
local HB_W = 34
local HB_H = 34
local CAT_HB = 8

M.TILE = TILE
M.COLS = COLS
M.ROWS = ROWS
M.SPEED = SPEED
M.FRAME_TIME = FRAME_TIME
M.CAT_FRAME_TIME = CAT_FRAME_TIME
M.MAX_HEARTS = MAX_HEARTS
M.INVULN_TIME = INVULN_TIME
M.HB_X = HB_X
M.HB_Y = HB_Y
M.HB_W = HB_W
M.HB_H = HB_H
M.CAT_HB = CAT_HB

function M.newStage(def)
  local s = {}
  s.name = def.name

  s.map = {}
  for r = 1, #def.map do
    s.map[r] = {}
    local row = def.map[r]
    for c = 1, #row do
      s.map[r][c] = row:sub(c, c)
    end
  end

  local startX, startY = 0, 0
  for r = 1, #s.map do
    for c = 1, #s.map[r] do
      if s.map[r][c] == "S" then
        startX = (c - 1) * TILE
        startY = (r - 1) * TILE
      end
    end
  end
  s.startX = startX
  s.startY = startY

  s.dog = {
    x = startX, y = startY,
    facing = "down", walking = false,
    animTime = 0, frame = 1,
  }

  s.cats = {}
  if def.cats then
    for i = 1, #def.cats do
      local cd = def.cats[i]
      local x = (cd.col - 1) * TILE
      local y = (cd.row - 1) * TILE
      local minPos, maxPos
      if cd.axis == "x" then
        minPos = x
        maxPos = x + cd.range * TILE
      else
        minPos = y
        maxPos = y + cd.range * TILE
      end
      s.cats[i] = {
        x = x, y = y, axis = cd.axis,
        minPos = minPos, maxPos = maxPos,
        speed = cd.speed, dir = 1,
        animTime = 0, frame = 1,
      }
    end
  end

  local bonesTotal = 0
  for r = 1, #s.map do
    for c = 1, #s.map[r] do
      if s.map[r][c] == "B" then
        bonesTotal = bonesTotal + 1
      end
    end
  end
  s.bonesTotal = bonesTotal
  s.bonesGot = 0

  s.ballGot = false
  s.flowersStepped = false
  s.hits = 0
  s.hearts = MAX_HEARTS
  s.invuln = 0

  s.missions = {}
  for i = 1, #def.missions do
    local kind = def.missions[i].kind
    local status = "todo"
    if kind == "no_flowers" or kind == "no_hit" then
      status = "done"
    end
    s.missions[i] = { kind = kind, status = status }
  end

  s.result = "play"
  s.message = ""
  s.messageTime = 0

  return s
end

function M.tileAt(s, px, py)
  local c = math.floor(px / TILE) + 1
  local r = math.floor(py / TILE) + 1
  if r < 1 or r > ROWS or c < 1 or c > COLS then
    return "T"
  end
  return s.map[r][c]
end

function M.isBlocked(ch)
  return ch == "T" or ch == "F"
end

function M.hitsWall(s, x, y)
  local x1 = x + HB_X
  local y1 = y + HB_Y
  local x2 = x + HB_X + HB_W - 0.01
  local y2 = y + HB_Y + HB_H - 0.01
  if M.isBlocked(M.tileAt(s, x1, y1)) then return true end
  if M.isBlocked(M.tileAt(s, x2, y1)) then return true end
  if M.isBlocked(M.tileAt(s, x1, y2)) then return true end
  if M.isBlocked(M.tileAt(s, x2, y2)) then return true end
  return false
end

function M.moveDog(s, dirX, dirY, dt)
  local step = SPEED * dt
  if dirX ~= 0 and dirY ~= 0 then
    step = step * (1 / math.sqrt(2))
  end
  local x = s.dog.x
  local y = s.dog.y
  if dirX ~= 0 then
    local nx = x + dirX * step
    if not M.hitsWall(s, nx, y) then
      x = nx
    end
  end
  if dirY ~= 0 then
    local ny = y + dirY * step