local Game = {}
Game.font = love.graphics.newFont("fonts/pixeled.ttf", 16)

local loading = true
local loadingTime = 0
local loadingDuration = 1
local barWidth = 300
local barHeight = 30
local screenWidth, screenHeight

function Game.loadAssets()
    screenWidth, screenHeight = love.graphics.getDimensions()

    anim8 = require 'libraries/anim8/anim8'
    require('objects/Player')  

    local playerSprites = {
        idle = love.graphics.newImage("sprites/player/idle.png"),
        walk = love.graphics.newImage("sprites/player/walk.png"),
        run  = love.graphics.newImage("sprites/player/run.png"),
        jump = love.graphics.newImage("sprites/player/jump.png")
    }

    for _, sheet in pairs(playerSprites) do
        sheet:setFilter("nearest", "nearest")
    end

    local idleGrid = anim8.newGrid(80, 80, playerSprites.idle:getWidth(), playerSprites.idle:getHeight())
    local walkGrid = anim8.newGrid(80, 80, playerSprites.walk:getWidth(), playerSprites.walk:getHeight())
    local runGrid  = anim8.newGrid(80, 80, playerSprites.run:getWidth(),  playerSprites.run:getHeight())
    local jumpGrid = anim8.newGrid(80, 80, playerSprites.jump:getWidth(), playerSprites.jump:getHeight())

    local animations = {
        side        = anim8.newAnimation(idleGrid('1-4', 1), 0.2),
        down        = anim8.newAnimation(idleGrid('1-4', 2), 0.2),
        up          = anim8.newAnimation(idleGrid('1-4', 3), 0.2),

        sideWalking = anim8.newAnimation(walkGrid('1-8', 1), 0.1),
        downWalking = anim8.newAnimation(walkGrid('1-8', 2), 0.1),
        upWalking   = anim8.newAnimation(walkGrid('1-8', 3), 0.1),

        sideRunning = anim8.newAnimation(runGrid('1-8', 1), 0.07),
        downRunning = anim8.newAnimation(runGrid('1-8', 2), 0.07),
        upRunning   = anim8.newAnimation(runGrid('1-8', 3), 0.07),

        sideJump    = anim8.newAnimation(jumpGrid('1-6', 1), 0.09),
        downJump    = anim8.newAnimation(jumpGrid('1-6', 2), 0.09),
        upJump      = anim8.newAnimation(jumpGrid('1-6', 3), 0.09),
    }

 

    player.load(playerSprites, animations)
end

function Game.update(dt)
    if loading then
        loadingTime = loadingTime + dt
        if loadingTime >= loadingDuration then
            loading = false
        end
    else
        player.update(dt)
    end
end

function Game.draw()
    if loading then
        Game.drawLoadingBar()
    else
        player.draw()
        player.debugDraw()
    end
end

function Game.drawLoadingBar()
    local progress = math.min(loadingTime / loadingDuration, 1)
    local x = (screenWidth - barWidth) / 2
    local y = (screenHeight - barHeight) / 2

    love.graphics.setColor(1, 1, 1) -- white border
    love.graphics.rectangle("line", x, y, barWidth, barHeight)

    love.graphics.setColor(1, 1, 1) -- white fill
    love.graphics.rectangle("fill", x + 2, y + 2, (barWidth - 4) * progress, barHeight - 4)

    love.graphics.setFont(Game.font)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("Loading...", x, y -40  , barWidth, "center")
end

return Game
