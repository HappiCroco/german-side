function love.conf(t)
    t.window = nil
    t.modules.graphics, t.modules.window = false, false -- sound stays on: silent lines are real sources
end
