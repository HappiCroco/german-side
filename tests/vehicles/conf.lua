function love.conf(t)
    t.window.width, t.window.height = 64, 64 -- the icon is a canvas, so a small window
    t.modules.audio, t.modules.sound = false, false
end
