local Game = require('src/Game')

-- The game renders to a fixed 1000x760 canvas that is scaled (letterboxed) to the window,
-- so it works in a resizable window and in fullscreen.
local VW, VH = 1000, 760
local canvas
local scale, ox, oy = 1, 0, 0

local function layout()
    local w, h = love.graphics.getDimensions()
    scale = math.min(w / VW, h / VH)
    ox, oy = (w - VW * scale) / 2, (h - VH * scale) / 2
end

local function toVirtual(x, y)
    return (x - ox) / scale, (y - oy) / scale
end

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    canvas = love.graphics.newCanvas(VW, VH)
    canvas:setFilter("nearest", "nearest")
    pcall(function() love.window.setIcon(love.image.newImageData("icon.png")) end)
    Game.loadAssets()
    layout()
end

function love.resize()
    layout()
end

function love.update(dt)
    Game.update(dt)
end

function love.draw()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.04, 0.05, 0.08, 1)
    love.graphics.setColor(1, 1, 1)
    Game.draw()
    love.graphics.setCanvas()

    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(canvas, ox, oy, 0, scale, scale)
end

function love.keypressed(key)
    if key == "f11" or (key == "f" and Game.isMenu()) then
        love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
        layout()
        return
    end
    Game.keypressed(key)
end

function love.mousepressed(x, y, button)
    if button ~= 1 then return end
    Game.mousepressed(toVirtual(x, y))
end

function love.mousemoved(x, y)
    Game.mousemoved(toVirtual(x, y))
end

function love.focus(f)
    Game.focus(f)
end
