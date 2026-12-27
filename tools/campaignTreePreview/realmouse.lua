-- BEFORE_FILE of the screen test: it puts its own mouse in place of the real one, and the map (mappage.lua, PLAY=1) wants the real one back.
GS_REAL_MOUSE = { getPosition = love.mouse.getPosition, getX = love.mouse.getX, getY = love.mouse.getY, isDown = love.mouse.isDown }
