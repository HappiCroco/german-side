-- quit instead of stopping on LOVE's error screen (nobody should have to press Esc)
function love.errorhandler(msg)
    print("ERROR: " .. debug.traceback(tostring(msg), 2))
    return function() return 1 end
end
function love.conf(t)
    t.identity = "germanSidePileTest"
    t.window = nil
    t.modules.window, t.modules.graphics, t.modules.audio, t.modules.sound = false, false, false, false
end
