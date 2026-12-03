-- Main menu: character select.
local Menu = { sel = 1, t = 0 }

local W, H = 1000, 760
local lg = love.graphics

local function fmtTime(t)
    return string.format("%02d:%02d", math.floor(t / 60), math.floor(t % 60))
end

function Menu.update(dt)
    Menu.t = Menu.t + dt
    for _, set in pairs(require('src/World').sets) do set.anims.down:update(dt) end
end

function Menu.draw(World, font, big)
    World.drawBackdrop(Menu.t)

    lg.setColor(0, 0, 0, 0.45)
    lg.rectangle("fill", 0, 0, W, H)

    lg.setFont(big)
    lg.setColor(0, 0, 0, 0.8)
    lg.printf("SURVIVORS", 4, 54, W, "center")
    lg.setColor(1, 0.85, 0.3)
    lg.printf("SURVIVORS", 0, 50, W, "center")
    lg.setFont(font)
    lg.setColor(0.9, 0.95, 1)
    lg.printf("Survive the horde. Level up. Repeat.", 0, 140, W, "center")

    for i, c in ipairs(World.CHARS) do
        local cx, cy = 50 + (i - 1) * 310, 205
        local selected = i == Menu.sel
        local lift = selected and -8 or 0
        lg.setColor(0.08, 0.1, 0.16, 0.92)
        lg.rectangle("fill", cx, cy + lift, 280, 390, 10, 10)
        if selected then lg.setColor(1, 0.85, 0.3) else lg.setColor(0.35, 0.45, 0.6) end
        lg.setLineWidth(selected and 4 or 2)
        lg.rectangle("line", cx, cy + lift, 280, 390, 10, 10)
        lg.setLineWidth(1)

        lg.setColor(1, 1, 1)
        local set = World.sets[c.id]
        lg.setColor(0, 0, 0, 0.3)
        lg.ellipse("fill", cx + 140, cy + 150 + lift, 36, 9)
        lg.setColor(1, 1, 1)
        set.anims.down:draw(set.sprites.idle, cx + 140, cy + 100 + lift, 0, 5, 5, 40, 40)

        local lh = font:getHeight() * font:getLineHeight()
        local y = cy + 165 + lift
        local function para(txt, r, g, b, x, w)
            lg.setColor(r, g, b)
            local _, lines = font:getWrap(txt, w)
            lg.printf(txt, x, y, w, "center")
            y = y + #lines * lh + 12
        end
        para(c.name, 1, 1, 1, cx, 280)
        para(c.desc, 0.75, 0.82, 0.95, cx + 14, 252)
        para("Start: " .. c.startName, 1, 0.75, 0.4, cx + 14, 252)
        lg.setColor(0.6, 0.9, 0.6)
        local best = World.getBest(c.id)
        lg.printf(best > 0 and ("Best " .. fmtTime(best)) or "Not played", cx, cy + 390 - lh - 16 + lift, 280, "center")
    end

    lg.setColor(1, 1, 1, 0.6 + 0.4 * math.sin(Menu.t * 4))
    lg.printf("ENTER / click to play", 0, H - 110, W, "center")
    lg.setColor(0.8, 0.85, 0.95, 0.8)
    lg.printf("Arrows / A D choose    M mute    ESC quit", 0, H - 60, W, "center")
end

function Menu.keypressed(key, start)
    if key == "left" or key == "a" then
        Menu.sel = (Menu.sel - 2) % 3 + 1
        require('src/Audio').play('select', 0.6)
    elseif key == "right" or key == "d" then
        Menu.sel = Menu.sel % 3 + 1
        require('src/Audio').play('select', 0.6)
    elseif key == "return" or key == "space" or key == "kpenter" then
        start(Menu.sel)
    elseif tonumber(key) and tonumber(key) >= 1 and tonumber(key) <= 3 then
        start(tonumber(key))
    end
end

function Menu.mousepressed(x, y, start)
    for i = 1, 3 do
        local cx = 50 + (i - 1) * 310
        if x >= cx and x <= cx + 280 and y >= 197 and y <= 595 then
            Menu.sel = i
            start(i)
        end
    end
end

return Menu
