function love.conf(t)
    t.identity = "germanSideBeutePreview"
    t.window.width, t.window.height = 64, 64 -- canvases need graphics, so a small window
    t.modules.audio, t.modules.sound = false, false
end

function love.errorhandler(msg)
    print("ERROR " .. tostring(msg) .. debug.traceback("", 2))
    os.exit(1)
end
