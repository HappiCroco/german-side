function love.conf(t)
    t.window = nil
    t.modules.graphics, t.modules.window, t.modules.audio, t.modules.sound = false, false, false, false
    t.identity = "germanSideHorseCartGame" -- (the game's saves stay in memory anyway)
end
