-- Screen-flow screenshot harness (written by Claude). Not a game file.
-- Copy the game files here and rename the game's main.lua to game_main.lua, then run lovec.exe <this folder>.
-- Hooks world.newStage to reach the stage state, drives the game with keypresses, and saves screenshots
-- to the save directory (identity "puppy-garden": %APPDATA%\LOVE\puppy-garden\shots\).
local world = require("world")
local s
local origNew = world.newStage
world.newStage = function(def)
    s = origNew(def)
    return s
end

love.filesystem.load("game_main.lua")()
local gameLoad, gameUpdate = love.load, love.update

local steps = {
    function() return "1_title" end,
    function() love.keypressed("return") end,
    function() return "2_stage1" end,
    function() s.message = "Not yet! Check your missions"; s.messageTime = 2; return "3_notyet" end,
    function() s.result = "clear"; s.message = "Stage clear! Press Enter"; return "4_clear" end,
    function() love.keypressed("return") end,
    function() return "5_stage2" end,
    function() s.hearts = 1; s.flowersStepped = true; s.bonesGot = 2; s.invuln = 0.05; return "6_stage2_hud" end,
    function() s.result = "clear"; love.keypressed("return") end,
    function() return "7_stage3" end,
    function() s.result = "fail"; s.message = "Out of hearts! Press R to retry"; return "8_fail" end,
    function() s.result = "clear"; love.keypressed("return") end,
    function() return "9_end" end,
    function() love.event.quit(0) end,
}
local frame, idx = 0, 1

function love.load(args)
    love.filesystem.createDirectory("shots")
    if gameLoad then gameLoad(args) end
end

function love.update(dt)
    if gameUpdate then gameUpdate(dt) end
    frame = frame + 1
    if frame % 10 == 0 and steps[idx] then
        local shot = steps[idx]()
        idx = idx + 1
        if shot then
            love.graphics.captureScreenshot("shots/" .. shot .. ".png")
            print("SHOT " .. shot)
        end
    end
end
