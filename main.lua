local Game = require('src/Game')

function love.load()
    Game.loadAssets()
end

function love.update(dt)
    Game.update(dt)
end

function love.draw()
    Game.draw()
end
