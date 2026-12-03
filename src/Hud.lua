-- In-game UI: HUD, level-up cards, pause, game over.
local Ui   = require('src/Ui')
local Defs = require('src/Defs')
local Save = require('src/Save')
local C    = Ui.C
local lg   = love.graphics

local Hud = {}
local W, H = 1000, 760

local function fmtTime(t)
    return string.format("%02d:%02d", math.floor(t / 60), math.floor(t % 60))
end

-- Floating damage numbers (world space).
function Hud.drawDamageTexts(texts)
    for _, t in ipairs(texts) do
        local a = math.min(1, t.t * 3)
        lg.setFont(Ui.fonts.s)
        local oy = Ui.ink.s.top
        lg.setColor(0, 0, 0, a * 0.8)
        lg.print(t.txt, t.x - 7, t.y - oy + 2)
        lg.setColor(1, 0.95, 0.55, a)
        lg.print(t.txt, t.x - 8, t.y - oy)
    end
end

---------------------------------------------------------------------------
-- Level-up cards
---------------------------------------------------------------------------
local CARD_W, CARD_H, CARD_GAP, CARD_Y = 280, 310, 28, 190

local function cardX(i, n)
    local total = n * CARD_W + (n - 1) * CARD_GAP
    return (W - total) / 2 + (i - 1) * (CARD_W + CARD_GAP)
end

function Hud.cardAt(x, y, n)
    for i = 1, n do
        local cx = cardX(i, n)
        if x >= cx and x <= cx + CARD_W and y >= CARD_Y and y <= CARD_Y + CARD_H then return i end
    end
end

local function drawCards(world)
    lg.setColor(0, 0, 0, 0.72)
    lg.rectangle("fill", 0, 0, W, H)
    Ui.text("xl", "LEVEL UP", 0, 92, W, "center", C.gold)
    Ui.text("m", "Choose an upgrade", 0, 152, W, "center", C.dim)

    local mx, my = love.mouse.getPosition()
    local n = #world.choices
    for i, u in ipairs(world.choices) do
        local cx = cardX(i, n)
        local border = u.weapon and C.gold or C.border
        local hover = false
        if world.mouse then
            hover = Hud.cardAt(world.mouse.x, world.mouse.y, n) == i
        end
        Ui.panel(cx, CARD_Y - (hover and 6 or 0), CARD_W, CARD_H, { border = border, line = hover and 3 or 2 })
        local top = CARD_Y - (hover and 6 or 0)

        -- key badge
        Ui.key(tostring(i), cx + 12, top + 12, "m")

        -- tag
        if u.weapon then
            local tag = u.level == 0 and "NEW WEAPON" or ("LEVEL " .. u.level .. " > " .. (u.level + 1))
            Ui.text("s", tag, cx, top + 20, CARD_W - 14, "right", u.level == 0 and C.green or C.gold)
        else
            Ui.text("s", "PASSIVE", cx, top + 20, CARD_W - 14, "right", C.dim)
        end

        -- icon in a medallion
        lg.setColor(0.04, 0.05, 0.09, 0.9)
        lg.circle("fill", cx + CARD_W / 2, top + 100, 46)
        Ui.color(border)
        lg.setLineWidth(2)
        lg.circle("line", cx + CARD_W / 2, top + 100, 46)
        lg.setLineWidth(1)
        Ui.icon(u.icon, cx + CARD_W / 2 - 32, top + 68, 4)

        Ui.text("m", u.name, cx + 10, top + 168, CARD_W - 20, "center", C.text)
        Ui.text("s", u.desc, cx + 16, top + 214, CARD_W - 32, "center", C.dim)

        -- weapon level pips
        if u.weapon then
            local pw, gap = 14, 4
            local total = u.max * pw + (u.max - 1) * gap
            local px = cx + (CARD_W - total) / 2
            for k = 1, u.max do
                if k <= u.level then lg.setColor(C.gold[1], C.gold[2], C.gold[3])
                elseif k == u.level + 1 then lg.setColor(C.green[1], C.green[2], C.green[3])
                else lg.setColor(0.2, 0.24, 0.34) end
                lg.rectangle("fill", px + (k - 1) * (pw + gap), top + CARD_H - 34, pw, 10, 2, 2)
            end
        end
    end
    Ui.text("s", "Press 1 / 2 / 3 or click", 0, H - 54, W, "center", C.dim)
end

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------
local function drawHeroPortrait(world, x, y, size)
    Ui.panel(x, y, size, size, { radius = 6, fill = { 0.05, 0.07, 0.12 } })
    local set = world.sets and world.sets[world.char.id]
    if set then
        lg.setScissor(x + 2, y + 2, size - 4, size - 4)
        lg.setColor(1, 1, 1)
        set.anims.down:draw(set.sprites.idle, x + size / 2, y + size / 2 + 8, 0, 1.8, 1.8, 40, 40)
        lg.setScissor()
    end
end

local function drawWeapons(world)
    local x = 14
    local y = H - 66
    for _, id in ipairs(Defs.WEAPON_ORDER) do
        local w = world.w[id]
        if w.lvl > 0 then
            local def = Defs.WEAPONS[id]
            local evo = world.evolved[id]
            Ui.panel(x, y, 52, 52, { border = evo and C.gold or C.border, radius = 6 })
            Ui.icon(def.icon, x + 10, y + 7, 2)
            -- level pips
            local pw, gap = 4, 2
            local total = def.max * pw + (def.max - 1) * gap
            local px = x + (52 - total) / 2
            for k = 1, def.max do
                if k <= w.lvl then Ui.color(evo and C.gold or C.green) else lg.setColor(0.2, 0.24, 0.34) end
                lg.rectangle("fill", px + (k - 1) * (pw + gap), y + 41, pw, 4)
            end
            if evo then Ui.icon("star", x + 38, y + 1, 1) end
            x = x + 60
        end
    end
end

local function drawDodge(world)
    local cd = player.jumpCd or 0
    local x, y, w, h = W - 14 - 140, H - 14 - 52, 140, 52
    Ui.panel(x, y, w, h, { radius = 6 })
    Ui.icon("dodge", x + 10, y + 10, 2, cd > 0 and 0.4 or 1)
    Ui.text("s", "DODGE", x + 50, y + 10, w - 56, "left", cd > 0 and C.dim or C.text)
    Ui.key("SPACE", x + 50, y + 28, "s")
    if cd > 0 then
        lg.setColor(0, 0, 0, 0.55)
        lg.rectangle("fill", x + 2, y + 2, (w - 4) * (cd / 1.5), h - 4, 5, 5)
    end
end

local function drawBossBar(world)
    local b = world.boss
    if not (b and not b.dead) then return end
    local w, x, y = 460, (W - 460) / 2, 104
    Ui.bar(x, y, w, 14, b.hp / b.maxHp, C.boss, { 0.2, 0.08, 0.28 })
    Ui.text("s", "BOSS", x, y + 22, w, "center", C.boss)
end

function Hud.draw(world)
    -- XP bar (full width)
    lg.setColor(0, 0, 0, 0.6)
    lg.rectangle("fill", 0, 0, W, 10)
    Ui.color(C.xp_d)
    lg.rectangle("fill", 0, 0, W, 8)
    Ui.color(C.xp)
    lg.rectangle("fill", 0, 0, W * math.min(1, world.xp / world.xpNext), 8)
    lg.setColor(1, 1, 1, 0.25)
    lg.rectangle("fill", 0, 1, W * math.min(1, world.xp / world.xpNext), 2)

    -- hero panel
    Ui.panel(14, 18, 276, 74, { radius = 8 })
    drawHeroPortrait(world, 22, 26, 58)
    Ui.icon("heart", 90, 30, 1.5)
    Ui.bar(122, 30, 158, 22, player.hp / player.maxHp, C.hp, C.hp_d,
        math.ceil(math.max(0, player.hp)) .. " / " .. player.maxHp, "m")
    Ui.text("m", "LV " .. world.level, 90, 66, 90, "left", C.gold)
    local nextTxt = math.floor(world.xp) .. " / " .. world.xpNext
    Ui.text("s", nextTxt, 150, 69, 130, "right", C.dim)

    -- timer
    local tw = 132
    Ui.panel((W - tw) / 2, 16, tw, 40, { radius = 8 })
    Ui.textInBox("l", fmtTime(world.time), (W - tw) / 2, 16, tw, 40, "center", C.text)

    -- counters
    Ui.panel(W - 14 - 168, 18, 168, 74, { radius = 8 })
    Ui.icon("skull", W - 14 - 168 + 12, 26, 2)
    Ui.textInBox("m", tostring(world.kills), W - 14 - 168 + 48, 26, 108, 32, "right", C.text)
    Ui.icon("coin", W - 14 - 168 + 12, 56, 2)
    Ui.textInBox("m", tostring(math.floor(world.coins)), W - 14 - 168 + 48, 56, 108, 32, "right", C.gold)

    drawBossBar(world)
    drawWeapons(world)
    drawDodge(world)

    -- first-run hint
    if world.time < 10 and Save.data.runs < 2 and not world.choices then
        local pw, ph = 420, 96
        local px, py = (W - pw) / 2, H - 170
        Ui.panel(px, py, pw, ph, { radius = 8 })
        local kw = Ui.key("WASD", px + 24, py + 16, "s")
        Ui.text("s", "or ARROWS: move", px + 24 + kw + 10, py + 21, 260, "left")
        local kw2 = Ui.key("SPACE", px + 24, py + 46, "s")
        Ui.text("s", "dodge (you can't be hit)", px + 24 + kw2 + 10, py + 51, 300, "left")
        Ui.text("s", "Weapons fire on their own. Collect gems!", px, py + ph - 20, pw, "center", C.gold)
    end

    -- banner
    if world.banner then
        local a = math.min(1, world.banner.t * 2)
        Ui.text("xl", world.banner.txt, 0, 150, W, "center", { 1, 0.85, 0.3, a }, true)
    end

    if world.paused then
        lg.setColor(0, 0, 0, 0.62)
        lg.rectangle("fill", 0, 0, W, H)
        Ui.text("xl", "PAUSED", 0, 190, W, "center", C.text)
        for i, it in ipairs(Hud.PAUSE_ITEMS) do
            local x, y, w, h = Hud.pauseRect(i)
            local sel = (world.pauseSel or 1) == i
            Ui.panel(x, y, w, h, { border = sel and C.gold or C.border, line = sel and 3 or 2,
                fill = sel and { 0.11, 0.13, 0.22 } or C.panel, radius = 8 })
            Ui.text("m", it.label, x + 24, y + (h - Ui.capHeight("m")) / 2, w - 100, "left", sel and C.gold or C.text)
            Ui.text("s", it.key, x, y + (h - Ui.capHeight("s")) / 2, w - 24, "right", C.dim)
        end
        Ui.text("s", "Coins collected are saved when you leave", 0, 600, W, "center", C.dim)
    end

    if world.choices then drawCards(world) end
    if world.victory then Hud.drawVictory(world) end
    if world.over then Hud.drawGameOver(world) end
end

---------------------------------------------------------------------------
-- Victory (survive WIN_TIME)
---------------------------------------------------------------------------
Hud.PAUSE_ITEMS = {
    { id = "resume",  label = "Resume",          key = "ESC" },
    { id = "restart", label = "Restart run",     key = "R" },
    { id = "hero",    label = "Change hero",     key = "H" },
    { id = "quit",    label = "Quit game",       key = "Q" },
}

function Hud.pauseRect(i)
    return 300, 270 + (i - 1) * 74, 400, 60
end

function Hud.pauseAt(x, y)
    for i = 1, #Hud.PAUSE_ITEMS do
        local rx, ry, rw, rh = Hud.pauseRect(i)
        if x >= rx and x <= rx + rw and y >= ry and y <= ry + rh then return i end
    end
end

function Hud.drawVictory(world)
    lg.setColor(0, 0, 0, 0.74)
    lg.rectangle("fill", 0, 0, W, H)
    Ui.icon("star", W / 2 - 40, 60, 5)
    Ui.text("xl", "VICTORY!", 0, 170, W, "center", C.gold)
    Ui.text("m", "You survived the horde", 0, 232, W, "center", C.text)

    local px, py, pw, ph = 270, 290, 460, 190
    Ui.panel(px, py, pw, ph, { radius = 10, border = C.gold })
    Ui.text("m", "Enemies slain", px + 34, py + 26, 240, "left", C.dim)
    Ui.text("m", tostring(world.kills), px + pw - 34 - 160, py + 26, 160, "right", C.text)
    Ui.text("m", "Level reached", px + 34, py + 66, 240, "left", C.dim)
    Ui.text("m", tostring(world.level), px + pw - 34 - 160, py + 66, 160, "right", C.text)
    Ui.icon("coin", px + 30, py + 110, 2)
    Ui.text("m", "Victory bonus", px + 72, py + 114, 240, "left", C.gold)
    Ui.text("m", "+" .. world.WIN_BONUS, px + pw - 34 - 160, py + 114, 160, "right", C.gold)

    local fy = py + ph + 36
    local k1 = Ui.key("ENTER", 250, fy, "m")
    Ui.text("m", "Endless mode", 250 + k1 + 12, fy + 4, 260, "left")
    local k2 = Ui.key("ESC", 600, fy, "m")
    Ui.text("m", "Finish run", 600 + k2 + 12, fy + 4, 200, "left")
end

---------------------------------------------------------------------------
-- Game over
---------------------------------------------------------------------------
function Hud.drawGameOver(world)
    lg.setColor(0, 0, 0, 0.78)
    lg.rectangle("fill", 0, 0, W, H)
    Ui.text("xl", "YOU DIED", 0, 100, W, "center", C.red)

    local px, py, pw, ph = 250, 190, 500, 285
    Ui.panel(px, py, pw, ph, { radius = 10 })

    local rows = {
        { "Survived", fmtTime(world.time), C.text },
        { "Enemies slain", tostring(world.kills), C.text },
        { "Level reached", tostring(world.level), C.text },
    }
    local y = py + 28
    for _, r in ipairs(rows) do
        Ui.text("m", r[1], px + 36, y, 260, "left", C.dim)
        Ui.text("m", r[2], px + pw - 36 - 200, y, 200, "right", r[3])
        y = y + 40
    end
    lg.setColor(1, 1, 1, 0.12)
    lg.rectangle("fill", px + 30, y, pw - 60, 2)
    y = y + 20

    local s = world.summary or { picked = 0, bonus = 0, total = 0 }
    Ui.icon("coin", px + 34, y - 4, 2)
    Ui.text("m", "Coins earned", px + 76, y, 220, "left", C.gold)
    Ui.text("m", "+" .. s.total, px + pw - 36 - 200, y, 200, "right", C.gold)
    local detail = s.picked .. " picked up  +  " .. s.bonus .. " survival"
    if (s.win or 0) > 0 then detail = detail .. "  +  " .. s.win .. " victory" end
    Ui.text("s", detail, px + 76, y + 30, 400, "left", C.dim)
    y = y + 66

    if world.newBest then
        Ui.icon("star", px + 34, y - 4, 2)
        Ui.text("m", "NEW BEST TIME!", px + 76, y, 380, "left", C.green)
    else
        Ui.text("m", "Best time", px + 36, y, 260, "left", C.dim)
        Ui.text("m", fmtTime(require('src/Save').best(world.char.id)), px + pw - 36 - 200, y, 200, "right", C.text)
    end

    -- footer keys
    local fy = py + ph + 34
    local k1 = Ui.key("R", 330, fy, "m")
    Ui.text("m", "Retry", 330 + k1 + 12, fy + 4, 150, "left")
    local k2 = Ui.key("ESC", 560, fy, "m")
    Ui.text("m", "Menu", 560 + k2 + 12, fy + 4, 150, "left")
end

return Hud
