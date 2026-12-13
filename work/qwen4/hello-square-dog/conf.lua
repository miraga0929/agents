-- dog.lua test harness window (Claude). Not a game file.
function love.conf(t)
    t.identity = "hello-square-dogtest"
    t.version = "11.5"
    t.window.title = "dog.lua harness"
    t.window.width = 800
    t.window.height = 600
    t.window.resizable = false
    t.modules.audio = false
    t.modules.sound = false
    t.modules.joystick = false
    t.modules.physics = false
    t.modules.video = false
end
