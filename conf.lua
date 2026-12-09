function love.conf(t)
    t.identity = "codex-pong"
    t.version = "11.5"
    t.window.title = "Pong"
    t.window.width = 960
    t.window.height = 640
    t.window.resizable = true
    t.window.minwidth = 720
    t.window.minheight = 480
    t.window.vsync = 1
    t.modules.physics = false
    t.modules.joystick = false
end
