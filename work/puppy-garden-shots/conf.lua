-- puppy-garden (Love2D 11.5) window settings. Written by Claude (structure); game code is written by Qwen4.
function love.conf(t)
    t.identity = "puppy-garden"
    t.version = "11.5"
    t.console = false

    t.window.title = "Puppy Garden"
    t.window.width = 800
    t.window.height = 600
    t.window.resizable = false
    t.window.vsync = 1

    -- not needed for this game
    t.modules.audio = false
    t.modules.sound = false
    t.modules.joystick = false
    t.modules.physics = false
    t.modules.video = false
end
