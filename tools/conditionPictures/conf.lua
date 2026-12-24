-- an error ends the tool at once, with its message (no error screen waiting for Esc)
function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

function love.conf(t)
    t.window.width, t.window.height = 64, 64 -- everything is drawn on canvases
    t.modules.audio, t.modules.sound = false, false
end
