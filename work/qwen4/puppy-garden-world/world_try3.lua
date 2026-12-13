```lua
local M = {}

M.TILE = 50
M.COLS = 16
M.ROWS = 10
M.SPEED = 200
M.FRAME_TIME = 0.15
M.CAT_FRAME_TIME = 0.3
M.MAX_HEARTS = 3
M.INVULN_TIME = 1.0
M.HB_X = 8
M.HB_Y = 12
M.HB_W = 34
M.HB_H = 34
M.CAT_HB = 8

local TILE = M.TILE
local COLS = M.COLS
local ROWS = M.ROWS
local SPEED = M.SPEED
local FRAME_TIME = M.FRAME_TIME
local CAT_FRAME_TIME = M.CAT_FRAME_TIME
local MAX_HEARTS = M.MAX_HEARTS
local INVULN_TIME = M.INVULN_TIME
local HB_X = M.HB_X
local HB_Y = M.HB_Y
local HB_W = M.HB_W
local HB_H = M.HB_H
local CAT_HB = M.CAT_HB

local VALID_TILES = {
    ["."] = true, ["S"] = true, ["T"] = true, ["F"] = true,
    ["P"] = true, ["L"] = true, ["B"] = true, ["O"] = true, ["H"] = true,
}

local VALID_KINDS = {
    bones = true, ball = true, no_flowers = true, no_hit = true, home = true,
}

function M.tileAt(s, px, py)
    local c = math.floor(px / TILE) + 1
    local r = math.floor(py / TILE) + 1
    if c < 1 or c > COLS or r < 1 or r > ROWS then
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
    local d = s.dog
    if dirX ~= 0 then
        local nx = d.x + dirX * step
        if not M.hitsWall(s, nx, d.y) then
            d.x = nx
        end
    end
    if dirY ~= 0 then
        local ny = d.y + dirY * step
        if not M.hitsWall(s, d.x, ny) then
            d.y = ny
        end
    end
end

function M.facingFor(dirX, dirY, current)
    if dirX < 0 then return "left" end
    if dirX > 0 then return "right" end
    if dirY < 0 then return "up" end
    if dirY > 0 then return "down" end
    return current
end

function M.updateAnim(d, dirX, dirY, dt)
    d.facing = M.facingFor(dirX, dirY, d.facing)
    if dirX ~= 0 or dirY ~= 0 then
        d.walking = true
        d.animTime = d.animTime + dt
        d.frame = math.floor(d.animTime / FRAME_TIME) % 2 + 1
    else
        d.walking = false
        d.animTime = 0
        d.frame = 1
    end
end

function M.updateCats(s, dt)
    for i = 1, #s.cats do
        local cat = s.cats[i]
        if cat.axis == "x" then
            cat.x = cat.x + cat.dir * cat.speed * dt
            if cat.x >= cat.maxPos then
                cat.x = cat.maxPos
                cat.dir = -1
            elseif cat.x <= cat.minPos then
                cat.x = cat.minPos
                cat.dir = 1
            end
        else
            cat.y = cat.y + cat.dir * cat.speed * dt
            if cat.y >= cat.maxPos then
                cat.y = cat.maxPos
                cat.dir = -1
            elseif cat.y <= cat.minPos then
                cat.y = cat.minPos
                cat.dir = 1
            end
        end
        cat.animTime = cat.animTime + dt
        cat.frame = math.floor(cat.animTime / CAT_FRAME_TIME) % 2 + 1
    end
end

function M.hurt(s)
    if s.invuln > 0 then return end
    s.hits = s.hits + 1
    s.hearts = s.hearts - 1
    s.dog.x = s.startX
    s.dog.y = s.startY
    s.dog.facing = "down"
    s.dog.walking = false
    s.dog.animTime = 0
    s.dog.frame = 1
    s.invuln = INVULN_TIME
    if s.hearts <= 0 then
        s.result = "fail"
        s.message = "Out of hearts! Press R to retry"
    end
end

function M.updateMissions(s)
    for i = 1, #s.missions do
        local m = s.missions[i]
        if m.kind == "bones" then
            if s.bonesGot >= s.bonesTotal then
                m.status = "done"
            else
                m.status = "todo"
            end
        elseif m.kind == "ball" then
            if s.ballGot then
                m.status = "done"
            else
                m.status = "todo"
            end
        elseif m.kind == "no_flowers" then
            if s.flowersStepped then
                m.status = "failed"
            else
                m.status = "done"
            end
        elseif m.kind == "no_hit" then
            if s.hits > 0 then
                m.status = "failed"
            else
                m.status = "done"
            end
        end
    end
end

function M.tryFinish(s)
    M.updateMissions(s)
    local hasFailed = false
    local hasTodo = false
    for i = 1, #s.missions do
        local m = s.missions[i]
        if m.kind ~= "home" then
            if m.status == "failed" then
                hasFailed = true
            elseif m.status == "todo" then
                hasTodo = true
            end
        end
    end
    if hasFailed then
        s.result = "fail"
        s.message = "Mission failed! Press R to retry"
    elseif hasTodo then
        s.message = "Not yet! Check your missions"
        s.messageTime = 2
    else
        for i = 1, #s.missions do
            if s.missions[i].kind == "home" then
                s.missions[i].status = "done"
            end
        end
        s.result = "clear"
        s.message = "Stage clear! Press Enter"
    end
end

function M.checkTile(s)
    local d = s.dog
    local px = d.x + 25
    local py = d.y + 29
    local c = math.floor(px / TILE) + 1
    local r = math.floor(py / TILE) + 1
    if c < 1 or c > COLS or r < 1 or r > ROWS then return end
    local ch = s.map[r][c]
    if ch == "B" then
        s.bonesGot = s.bonesGot + 1
        s.map[r][c] = "."
    elseif ch == "O" then
        s.ballGot = true
        s.map[r][c] = "."
    elseif ch == "L" then
        s.flowersStepped = true
    elseif ch == "P" then
        M.hurt(s)
    elseif ch == "H" then
        M.tryFinish(s)
    end
end

function M.checkCats(s)
    if s.invuln > 0 then return end
    local d = s.dog
    local ax = d.x + HB_X
    local ay = d.y + HB_Y
    for i = 1, #s.cats do
        local cat = s.cats[i]
        local bx = cat.x + CAT_HB
        local by = cat.y + CAT_HB
        local bw = HB_W
        local bh = HB_H
        if ax < bx + bw and bx < ax + HB_W and ay < by + bh and by < ay + HB_H then
            M.hurt(s)
            return
        end
    end
end

function M.update(s, dirX, dirY, dt)
    if s.result ~= "play" then return end
    if s.invuln > 0 then
        s.invuln = s.invuln - dt
        if s.invuln < 0 then s.invuln = 0 end
    end
    if s.messageTime > 0 then
        s.messageTime = s.messageTime - dt
        if s.messageTime < 0 then s.messageTime = 0 end
    end
    M.moveDog(s, dirX, dirY, dt)
    M.updateAnim(s.dog, dirX, dirY, dt)
    M.updateCats(s, dt)
    M.checkTile(s)
    if s.result == "play" then
        M.checkCats(s)
    end
    M.updateMissions(s)
end

function M.missionText(s, m)
    if m.kind == "bones" then
        return string.format("Collect bones %d/%d", s.bonesGot, s.bonesTotal)
    elseif m.kind == "ball" then
        return "Find the ball"
    elseif m.kind == "no_flowers" then
        return "Don't step on flowers"
    elseif m.kind == "no_hit" then
        return "Don't get hurt"
    elseif m.kind == "home" then
        return "Go home"
    end
end

function M.newStage(def)
    local map = {}
    for r = 1, ROWS do
        map[r] = {}
        for c = 1, COLS do
            map[r][c] = def.map[r]:sub(c, c)
        end
    end

    local startX, startY = 0, 0
    local bonesTotal = 0
    for r = 1, ROWS do
        for c = 1, COLS do
            local ch = map[r][c]
            if ch == "S" then
                startX = (c - 1) * TILE
                startY = (r - 1) * TILE
            elseif ch == "B" then
                bonesTotal = bonesTotal + 1
            end
        end
    end

    local cats = {}
    if def.cats then
        for i = 1, #def.cats do
            local cd = def.cats[i]
            local cx = (cd.col - 1) * TILE
            local cy = (cd.row - 1) * TILE
            local cat = {
                x = cx,
                y = cy,
                axis = cd.axis,
                speed = cd.speed,
                dir = 1,
                animTime = 0,
                frame = 1,
            }
            if cd.axis == "x" then
                cat.minPos = cx
                cat.maxPos = cx + cd.range * TILE
            else
                cat.minPos = cy
                cat.maxPos = cy + cd.range * TILE
            end
            cats[#cats + 1] = cat
        end
    end

    local missions = {}
    for i = 1, #def.missions do
        local md = def.missions[i]
        local status
        if md.kind == "no_flowers" or md.kind == "no_hit" then
            status = "done"
        else
            status = "todo"
        end
        missions[#missions + 1] = { kind = md.kind, status = status }
    end

    return {
        name = def.name,
        map = map,
        startX = startX,
        startY = startY,
        dog = {
            x = startX,
            y = startY,
            facing = "down",
            walking = false,
            animTime = 0,
            frame = 1,
        },
        cats = cats,
        bonesTotal = bonesTotal,
        bonesGot = 0,
        ballGot = false,
        flowersStepped = false,
        hits = 0,
        hearts = MAX_HEARTS,
        invuln = 0,
        missions = missions,
        result = "play",
        message = "",
        messageTime = 0,
    }
end

function M.validateStage(def)
    -- 1. map check
    if not def.map or #def.map ~= ROWS then
        return false, "map must have 10 rows"
    end
    for r = 1, ROWS do
        local row = def.map[r]
        if type(row) ~= "string" or #row ~= COLS then
            return false, "each row must have 16 characters"
        end
        for c = 1, COLS do
            local ch = row:sub(c, c)
            if not VALID_TILES[ch] then
                return false, "invalid tile character: " .. ch
            end
        end
    end

    -- 2. S and H count
    local sCount, hCount = 0, 0
    for r = 1, ROWS do
        for c = 1, COLS do
            local ch = def.map[r]:sub(c, c)
            if ch == "S" then sCount = sCount + 1 end
            if ch == "H" then hCount = hCount + 1 end
        end
    end
    if sCount ~= 1 then
        return false, "map must have exactly 1 S"
    end
    if hCount ~= 1 then
        return false, "map must have exactly 1 H"
    end

    -- 3. missions check
    if not def.missions or #def.missions < 1 then
        return false, "must have at least 1 mission"
    end
    local lastMission = def.missions[#def.missions]
    if lastMission.kind ~= "home" then
        return false, "last mission must be home"
    end
    local homeCount = 0
    local seenKinds = {}
    for i = 1, #def.missions do
        local kind = def.missions[i].kind
        if not VALID_KINDS[kind] then
            return false, "invalid mission kind: " .. tostring(kind)
        end
        if kind == "home" then
            homeCount = homeCount + 1
        end
        if seenKinds[kind] then
            return false, "duplicate mission kind: " .. kind
        end
        seenKinds[kind] = true
    end
    if homeCount ~= 1 then
        return false, "must have exactly 1 home mission"
    end

    -- 4. bones / B check
    local bCount = 0
    for r = 1, ROWS do
        for c = 1, COLS do
            if def.map[r]:sub(c, c) == "B" then
                bCount = bCount + 1
            end
        end
    end
    if seenKinds["bones"] then
        if bCount < 1 then
            return false, "bones mission requires at least 1 B on map"
        end
    else
        if bCount ~= 0 then
            return false, "B on map requires bones mission"
        end
    end

    -- 5. ball / O check
    local oCount = 0
    for r = 1, ROWS do
        for c = 1, COLS do
            if def.map[r]:sub(c, c) == "O" then
                oCount = oCount + 1
            end
        end
    end
    if seenKinds["ball"] then
        if oCount ~= 1 then
            return false, "ball mission requires exactly 1 O on map"
        end
    else
        if oCount ~= 0 then
            return false, "O on map requires ball mission"
        end
    end

    -- 6. cat validation
    if def.cats then
        for i = 1, #def.cats do
            local cat = def.cats[i]
            if cat.axis ~= "x" and cat.axis ~= "y" then
                return false, "cat axis must be x or y"
            end
            if type(cat.range) ~= "number" or cat.range ~= math.floor(cat.range)
                or cat.range < 1 or cat.range > 6 then
                return false, "cat range must be integer 1-6"
            end
            if type(cat.speed) ~= "number" or cat.speed < 40 or cat.speed > 150 then
                return false, "cat speed must be 40-150"
            end
            local col, row = cat.col, cat.row
            local dc, dr
            if cat.axis == "x" then
                dc, dr = 1, 0
            else
                dc, dr = 0, 1
            end
            for step = 0, cat.range do
                local cc = col + dc * step
                local rr = row + dr * step
                if cc < 1 or cc > COLS or rr < 1 or rr > ROWS then
                    return false, "cat path goes out of map"
                end
                local ch = def.map[rr]:sub(cc, cc)
                if ch == "T" or ch == "F" or ch == "S" then
                    return false, "cat path contains blocked tile"
                end
            end
        end
    end

    -- 7. BFS reachability
    local passable = {}
    for r = 1, ROWS do
        passable[r] = {}
        for c = 1, COLS do
            local ch = def.map[r]:sub(c, c)
            if ch ~= "T" and ch ~= "F" and ch ~= "P" then
                if ch ~= "L" or not seenKinds["no_flowers"] then
                    passable[r][c] = true
                else
                    passable[r][c] = false
                end
            else
                passable[r][c] = false
            end
        end
    end

    local startC, startR = 0, 0
    for r = 1, ROWS do
        for c = 1, COLS do
            if def.map[r]:sub(c, c) == "S" then
                startC = c
                startR = r
            end
        end
    end

    local visited = {}
    for r = 1, ROWS do
        visited[r] = {}
        for c = 1, COLS do
            visited[r][c] = false
        end
    end

    local queue = {{r = startR, c = startC}}
    visited[startR][startC] = true
    local head = 1
    local dirs = {{0, -1}, {0, 1}, {-1, 0}, {1, 0}}
    while head <= #queue do
        local cur = queue[head]
        head = head + 1
        for d = 1, 4 do
            local nc = cur.c + dirs[d][1]
            local nr = cur.r + dirs[d][2]
            if nc >= 1 and nc <= COLS and nr >= 1 and nr <= ROWS then
                if passable[nr][nc] and not visited[nr][nc] then
                    visited[nr][nc] = true
                    queue[#queue + 1] = {r = nr, c = nc}
                end
            end
        end
    end

    for r = 1, ROWS do
        for c = 1, COLS do
            local ch = def.map[r]:sub(c, c)
            if ch == "B" or ch == "O" or ch == "H" then
                if not visited[r][c] then
                    return false, "not all items and home are reachable from start"
                end
            end
        end
    end

    return true
end

return M
```