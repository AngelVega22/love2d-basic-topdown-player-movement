-- Main menu: hero select + permanent-upgrade shop.
local Ui    = require('src/Ui')
local Defs  = require('src/Defs')
local Save  = require('src/Save')
local Audio = require('src/Audio')
local C     = Ui.C
local lg    = love.graphics

local Menu = { sel = 1, t = 0, screen = "select", shopSel = 1, toast = nil }

local W, H = 1000, 760
local N = #Defs.CHARS
local CARD_W, CARD_H, CARD_GAP, CARD_Y = 176, 380, 12, 170

local function fmtTime(t)
    return string.format("%02d:%02d", math.floor(t / 60), math.floor(t % 60))
end

local function cardX(i)
    local total = N * CARD_W + (N - 1) * CARD_GAP
    return (W - total) / 2 + (i - 1) * (CARD_W + CARD_GAP)
end

local function say(txt, color)
    Menu.toast = { txt = txt, t = 2.0, color = color or C.text }
end

function Menu.update(dt)
    Menu.t = Menu.t + dt
    if Menu.toast then
        Menu.toast.t = Menu.toast.t - dt
        if Menu.toast.t <= 0 then Menu.toast = nil end
    end
    for _, set in pairs(require('src/World').sets) do set.anims.down:update(dt) end
end

---------------------------------------------------------------------------
-- Shared bits
---------------------------------------------------------------------------
local function drawCoins()
    local w = 150
    Ui.panel(W - 14 - w, 14, w, 40, { radius = 8 })
    Ui.icon("coin", W - 14 - w + 10, 22, 2)
    Ui.textInBox("m", tostring(math.floor(Save.coins())), W - 14 - w + 46, 14, w - 56, 40, "right", C.gold)
end

local function drawFooter(items)
    local total = 0
    local parts = {}
    for _, it in ipairs(items) do
        local kw = Ui.textWidth("s", it[1]) + 10
        local tw = Ui.textWidth("s", it[2])
        parts[#parts + 1] = { it[1], it[2], kw, tw }
        total = total + kw + 8 + tw + 28
    end
    local x = (W - total + 28) / 2
    local y = H - 44
    for _, p in ipairs(parts) do
        Ui.key(p[1], x, y, "s")
        Ui.text("s", p[2], x + p[3] + 8, y + 4, nil, "left", C.dim)
        x = x + p[3] + 8 + p[4] + 28
    end
end

local function drawToast()
    if not Menu.toast then return end
    local a = math.min(1, Menu.toast.t * 2)
    local tw = Ui.textWidth("m", Menu.toast.txt) + 40
    lg.setColor(0, 0, 0, 0.7 * a)
    lg.rectangle("fill", (W - tw) / 2, H - 112, tw, 36, 6, 6)
    Ui.text("m", Menu.toast.txt, 0, H - 102, W, "center", { Menu.toast.color[1], Menu.toast.color[2], Menu.toast.color[3], a })
end

---------------------------------------------------------------------------
-- Hero select
---------------------------------------------------------------------------
local function drawSelect(World)
    Ui.text("xl", Defs.TITLE, 4, 44, W, "center", { 0, 0, 0, 0.8 }, false)
    Ui.text("xl", Defs.TITLE, 0, 40, W, "center", C.gold, false)
    Ui.text("m", "Survive the horde. Level up. Repeat.", 0, 106, W, "center", C.text)
    drawCoins()

    for i, c in ipairs(Defs.CHARS) do
        local x = cardX(i)
        local selected = i == Menu.sel
        local unlocked = Save.isUnlocked(c.id)
        local lift = selected and -10 or 0
        local y = CARD_Y + lift
        Ui.panel(x, y, CARD_W, CARD_H, {
            border = selected and C.gold or C.border, line = selected and 4 or 2,
            fill = selected and { 0.11, 0.13, 0.22 } or C.panel })

        -- portrait
        local set = World.sets[c.id]
        lg.setColor(0, 0, 0, 0.3)
        lg.ellipse("fill", x + CARD_W / 2, y + 112, 30, 8)
        if unlocked then lg.setColor(1, 1, 1) else lg.setColor(0.08, 0.08, 0.12) end
        set.anims.down:draw(set.sprites.idle, x + CARD_W / 2, y + 66, 0, 3.4, 3.4, 40, 40)

        local ty = y + 140
        Ui.text("m", c.name, x, ty, CARD_W, "center", unlocked and C.text or C.dim)
        ty = ty + Ui.capHeight("m") + 12
        Ui.text("s", c.desc, x + 10, ty, CARD_W - 20, "center", C.dim)
        ty = ty + Ui.lines("s", c.desc, CARD_W - 20) * Ui.lineHeight("s") + 8

        -- start weapon
        local wdef = Defs.WEAPONS[c.start]
        Ui.icon(wdef.icon, x + 14, ty - 3, 1.5)
        Ui.text("s", wdef.name, x + 42, ty + 2, CARD_W - 50, "left", C.gold)
        ty = ty + 30

        -- stats
        Ui.text("s", "HP " .. c.hp, x + 14, ty, CARD_W - 28, "left", C.text)
        Ui.text("s", "SPD " .. math.floor(c.speed * 100) .. "%", x + 14, ty + 16, CARD_W - 28, "left", C.text)
        Ui.text("s", "DMG " .. math.floor(c.dmg * 100) .. "%", x + 14, ty + 32, CARD_W - 28, "left", C.text)

        -- footer of the card
        local fy = y + CARD_H - 30
        if unlocked then
            local best = Save.best(c.id)
            Ui.text("s", best > 0 and ("BEST " .. fmtTime(best)) or "NOT PLAYED", x, fy, CARD_W, "center", C.green)
            if Save.wins(c.id) > 0 then Ui.icon("star", x + CARD_W - 28, y + 10, 1.5) end
        else
            lg.setColor(0, 0, 0, 0.55)
            lg.rectangle("fill", x + 3, y + 3, CARD_W - 6, CARD_H - 6, 6, 6)
            Ui.icon("lock", x + CARD_W / 2 - 16, y + 56, 2)
            local afford = Save.coins() >= c.cost
            Ui.icon("coin", x + CARD_W / 2 - 34, fy - 6, 1.5)
            Ui.text("m", tostring(c.cost), x + CARD_W / 2 - 8, fy - 2, 60, "left", afford and C.gold or C.red)
        end
    end

    local sel = Defs.CHARS[Menu.sel]
    local hint = Save.isUnlocked(sel.id) and "Play" or ("Unlock (" .. sel.cost .. ")")
    drawFooter({ { "ENTER", hint }, { "A D", "Choose" }, { "TAB", "Upgrades" }, { "M", "Mute" }, { "F", "Fullscreen" }, { "ESC", "Quit" } })
    drawToast()
end

---------------------------------------------------------------------------
-- Shop
---------------------------------------------------------------------------
local ROW_H, ROW_GAP, ROW_Y, ROW_X, ROW_W = 58, 8, 120, 120, 760

local function drawShop()
    Ui.text("xl", "UPGRADES", 0, 40, W, "center", C.gold)
    Ui.text("m", "Permanent bonuses for every run", 0, 100, W, "center", C.dim)
    drawCoins()

    for i, item in ipairs(Defs.SHOP) do
        local y = ROW_Y + (i - 1) * (ROW_H + ROW_GAP)
        local lvl = Save.level(item.id)
        local maxed = lvl >= item.max
        local cost = Defs.shopCost(item, lvl)
        local afford = Save.coins() >= cost
        local selected = i == Menu.shopSel
        Ui.panel(ROW_X, y, ROW_W, ROW_H, { border = selected and C.gold or C.border, line = selected and 3 or 2,
            fill = selected and { 0.11, 0.13, 0.22 } or C.panel })
        Ui.icon(item.icon, ROW_X + 14, y + 13, 2)
        Ui.text("m", item.name, ROW_X + 62, y + 12, 260, "left", C.text)
        Ui.text("s", item.desc, ROW_X + 62, y + 36, 280, "left", C.dim)

        -- pips
        local pw, gap = 22, 6
        local px = ROW_X + 360
        for k = 1, item.max do
            if k <= lvl then Ui.color(C.gold) else lg.setColor(0.2, 0.24, 0.34) end
            lg.rectangle("fill", px + (k - 1) * (pw + gap), y + 22, pw, 14, 3, 3)
        end

        if maxed then
            Ui.text("m", "MAX", ROW_X, y + 19, ROW_W - 20, "right", C.green)
        else
            Ui.text("m", tostring(cost), ROW_X, y + 19, ROW_W - 58, "right", afford and C.gold or C.red)
            Ui.icon("coin", ROW_X + ROW_W - 44, y + 13, 2)
        end
    end
    drawFooter({ { "ENTER", "Buy" }, { "UP DOWN", "Select" }, { "ESC", "Back" } })
    drawToast()
end

---------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------
function Menu.draw(World)
    World.drawBackdrop(Menu.t)
    lg.setColor(0, 0, 0, 0.45)
    lg.rectangle("fill", 0, 0, W, H)
    if Menu.screen == "shop" then drawShop() else drawSelect(World) end
end

local function tryBuyUpgrade(i)
    local item = Defs.SHOP[i]
    local lvl = Save.level(item.id)
    if lvl >= item.max then Audio.play('deny', 0.8); say("Already maxed", C.dim); return end
    if Save.buyUpgrade(item.id, Defs.shopCost(item, lvl), item.max) then
        Audio.play('buy', 1)
        say(item.name .. " upgraded!", C.green)
    else
        Audio.play('deny', 0.8)
        say("Not enough coins", C.red)
    end
end

local function activate(i, start)
    local c = Defs.CHARS[i]
    if Save.isUnlocked(c.id) then
        start(i)
    elseif Save.unlock(c.id, c.cost) then
        Audio.play('revive', 0.9)
        say(c.name .. " unlocked!", C.green)
    else
        Audio.play('deny', 0.8)
        say("Need " .. c.cost .. " coins", C.red)
    end
end

function Menu.keypressed(key, start)
    if Menu.screen == "shop" then
        if key == "up" or key == "w" then
            Menu.shopSel = (Menu.shopSel - 2) % #Defs.SHOP + 1; Audio.play('select', 0.5)
        elseif key == "down" or key == "s" then
            Menu.shopSel = Menu.shopSel % #Defs.SHOP + 1; Audio.play('select', 0.5)
        elseif key == "return" or key == "space" then tryBuyUpgrade(Menu.shopSel)
        elseif key == "escape" or key == "tab" then Menu.screen = "select" end
        return
    end
    if key == "left" or key == "a" then
        Menu.sel = (Menu.sel - 2) % N + 1; Audio.play('select', 0.5)
    elseif key == "right" or key == "d" then
        Menu.sel = Menu.sel % N + 1; Audio.play('select', 0.5)
    elseif key == "return" or key == "space" or key == "kpenter" then
        activate(Menu.sel, start)
    elseif key == "tab" then
        Menu.screen = "shop"; Audio.play('select', 0.7)
    end
end

function Menu.mousepressed(x, y, start)
    if Menu.screen == "shop" then
        for i = 1, #Defs.SHOP do
            local ry = ROW_Y + (i - 1) * (ROW_H + ROW_GAP)
            if x >= ROW_X and x <= ROW_X + ROW_W and y >= ry and y <= ry + ROW_H then
                Menu.shopSel = i
                tryBuyUpgrade(i)
            end
        end
        return
    end
    for i = 1, N do
        local cx = cardX(i)
        if x >= cx and x <= cx + CARD_W and y >= CARD_Y and y <= CARD_Y + CARD_H then
            if Menu.sel == i then activate(i, start) else Menu.sel = i; Audio.play('select', 0.5) end
        end
    end
end

return Menu
