-- an error ends the test at once, with its message (no error screen waiting for Esc)
function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

function love.conf(t)
    t.window = nil
    t.modules.graphics, t.modules.window = false, false -- sound stays on: silent lines are real sources
end
