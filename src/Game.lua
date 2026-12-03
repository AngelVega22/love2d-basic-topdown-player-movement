-- Top-level state machine: loading -> menu <-> play.
local Game = {}

local Ui, Save, Audio, World, Menu
local state = "loading"
local loadingTime, loadingDuration = 0, 0.7

local HERO_IDS = { "arcane", "pyro", "warden", "druid", "storm" }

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

function Game.loadAssets()
    anim8 = require 'libraries/anim8/anim8'
    Ui = require('src/Ui')
    Ui.init()
    Save = require('src/Save')
    Save.load()
    Audio = require('src/Audio')
    require('objects/Player')

    local sets = {}
    for _, id in ipairs(HERO_IDS) do sets[id] = buildSet(id) end
    player.load(sets.arcane.sprites, sets.arcane.anims)

    World = require('src/World')
    World.sets = sets
    World.loadAssets()
    World.reset()
    World.onQuit = function() state = "menu" end
    Menu = require('src/Menu')
end

local function start(i)
    World.reset(World.CHARS[i])
    Audio.play('select', 1)
    state = "play"
end

function Game.isMenu() return state == "menu" end

function Game.update(dt)
    if state == "loading" then
        loadingTime = loadingTime + dt
        if loadingTime >= loadingDuration then state = "menu" end
    elseif state == "menu" then
        Menu.update(dt)
    else
        World.update(dt)
    end
end

local function drawLoading()
    local C = Ui.C
    love.graphics.setColor(0.06, 0.08, 0.12)
    love.graphics.rectangle("fill", 0, 0, 1000, 760)
    Ui.text("xl", require('src/Defs').TITLE, 0, 280, 1000, "center", C.gold)
    local progress = math.min(loadingTime / loadingDuration, 1)
    Ui.bar(350, 380, 300, 16, progress, C.xp, C.xp_d)
    Ui.text("s", "Loading...", 0, 410, 1000, "center", C.dim)
end

function Game.draw()
    if state == "loading" then
        drawLoading()
    elseif state == "menu" then
        Menu.draw(World)
    else
        World.draw()
    end
end

function Game.keypressed(key)
    if state == "loading" then return end
    if key == "m" then Audio.toggleMute() end
    if state == "menu" then
        if key == "escape" and Menu.screen == "select" then love.event.quit() end
        Menu.keypressed(key, start)
    else
        World.keypressed(key)
    end
end

function Game.mousepressed(x, y)
    if state == "loading" then return end
    if state == "menu" then Menu.mousepressed(x, y, start) else World.mousepressed(x, y) end
end

function Game.mousemoved(x, y)
    if World then
        World.mouse = { x = x, y = y }
        if World.paused then
            local i = require('src/Hud').pauseAt(x, y)
            if i then World.pauseSel = i end
        end
    end
end

function Game.focus(f)
    if not f and state == "play" and not World.over and not World.choices then World.paused = true end
end

return Game
