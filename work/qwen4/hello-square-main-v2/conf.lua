-- hello-square (Love2D 11.5) window settings. Written by Claude (structure); main.lua is written by Qwen4.
function love.conf(t)
    t.identity = "hello-square"
    t.version = "11.5"
    t.console = false

    t.window.title = "hello-square"
    t.window.width = 800
    t.window.height = 600
    t.window.resizable = false
    t.window.vsync = 1

    -- not needed for this test
    t.modules.audio = false
    t.modules.sound = false
    t.modules.joystick = false
    t.modules.physics = false
    t.modules.video = false
end
