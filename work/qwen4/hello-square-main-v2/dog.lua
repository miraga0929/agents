-- STUB written by Claude, only for testing main.lua (task B). Not the real dog.lua.
-- Same interface as game plan 5.1: dog.draw(x, y, facing, frame).
local dog = {}

local VALID = { up = true, down = true, left = true, right = true }

function dog.draw(x, y, facing, frame)
    if not VALID[facing] then error("unknown facing: " .. tostring(facing)) end
    if frame ~= 1 and frame ~= 2 then error("bad frame: " .. tostring(frame)) end
    love.graphics.setColor(0.85, 0.6, 0.35)
    love.graphics.rectangle("fill", x, y, 50, 50)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setLineWidth(1)
end

return dog
