function love.conf(t)
    t.identity = "germanSideRibbonPreview"
    t.window.width, t.window.height = 64, 64 -- canvases need graphics, so a small window
    t.modules.audio, t.modules.sound = false, false
end
