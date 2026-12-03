local Game = {}
local World
Game.font = love.graphics.newFont("fonts/Pixeled.ttf", 16)
Game.fontBig = love.graphics.newFont("fonts/Pixeled.ttf", 44)
Game.font:setLineHeight(0.6)
local Menu
local state = "menu"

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

    local function buildSet(id)
        local dir = "sprites/player/" .. id .. "/"
        local sprites = {
            idle = love.graphics.newImage(dir .. "idle.png"),
            walk = love.graphics.newImage(dir .. "walk.png"),
            run  = love.graphics.newImage(dir .. "run.png"),
            jump = love.graphics.newImage(dir .. "jump.png"),
        }
        for _, sheet in pairs(sprites) do sheet:setFilter("nearest", "nearest") end

        local function grid(img) return anim8.newGrid(80, 80, img:getWidth(), img:getHeight()) end
        local idleGrid, walkGrid = grid(sprites.idle), grid(sprites.walk)
        local runGrid, jumpGrid = grid(sprites.run), grid(sprites.jump)

        local anims = {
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
        return { sprites = sprites, anims = anims }
    end

    local sets = {}
    for _, id in ipairs({ "arcane", "pyro", "warden" }) do sets[id] = buildSet(id) end
    local playerSprites, animations = sets.arcane.sprites, sets.arcane.anims

    player.load(playerSprites, animations)
    World = require('src/World')
    World.sets = sets
    World.loadAssets()
    World.reset()
    Menu = require('src/Menu')
    World.onQuit = function() state = 'menu' end
end

function Game.update(dt)
    if loading then
        loadingTime = loadingTime + dt
        if loadingTime >= loadingDuration then
            loading = false
        end
    elseif state == 'menu' then
        Menu.update(dt)
    else
        World.update(dt)
    end
end

function Game.draw()
    if loading then
        Game.drawLoadingBar()
    elseif state == 'menu' then
        Menu.draw(World, Game.font, Game.fontBig)
    else
        World.draw(Game.font, Game.fontBig)
    end
end

local function start(i)
    World.reset(World.CHARS[i])
    require('src/Audio').play('select', 1)
    state = 'play'
end

function Game.keypressed(key)
    if loading then return end
    if key == 'm' then require('src/Audio').toggleMute() end
    if state == 'menu' then
        if key == 'escape' then love.event.quit() end
        Menu.keypressed(key, start)
    else
        World.keypressed(key)
    end
end

function Game.mousepressed(x, y)
    if loading then return end
    if state == 'menu' then Menu.mousepressed(x, y, start) else World.mousepressed(x, y) end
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
