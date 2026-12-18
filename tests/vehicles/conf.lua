-- an error ends the test at once, with its message (no error screen waiting for Esc)
function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

function love.conf(t)
    t.window.width, t.window.height = 64, 64 -- the icon is a canvas, so a small window
    t.modules.audio, t.modules.sound = false, false
end
