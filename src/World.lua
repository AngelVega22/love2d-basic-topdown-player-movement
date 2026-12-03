-- Survivors-like core: enemies, auto weapons, XP, level-up choices, HUD.
local World = {}

local lg = love.graphics
local W, H = 1000, 760
local TILE = 64
local PLAYER_R = 18

local TYPES = {
    slime = { hp = 12, speed = 62,  dmg = 8,  r = 14, xp = 1, color = { 0.30, 0.85, 0.40 } },
    bat   = { hp = 6,  speed = 135, dmg = 5,  r = 10, xp = 1, color = { 0.70, 0.45, 0.95 } },
    brute = { hp = 70, speed = 48,  dmg = 18, r = 26, xp = 6, color = { 0.90, 0.30, 0.30 } },
}

local function dist(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

---------------------------------------------------------------------------
-- Upgrades
---------------------------------------------------------------------------
local UPGRADES = {
    { id = "bolt",   max = 8, weapon = true, name = "Magic Bolt",     desc = "+1 bolt, more damage and pierce",
      level = function() return World.w.bolt.lvl end,
      apply = function() World.w.bolt.lvl = World.w.bolt.lvl + 1 end },
    { id = "orbit",  max = 6, weapon = true, name = "Orbiting Orbs",  desc = "Orbs circle you and burn enemies",
      level = function() return World.w.orbit.lvl end,
      apply = function() World.w.orbit.lvl = World.w.orbit.lvl + 1 end },
    { id = "nova",   max = 6, weapon = true, name = "Nova",           desc = "Shockwave that blasts everything near you",
      level = function() return World.w.nova.lvl end,
      apply = function() World.w.nova.lvl = World.w.nova.lvl + 1 end },
    { id = "power",  name = "Power",   desc = "+15% damage",
      apply = function() World.stat.damage = World.stat.damage + 0.15 end },
    { id = "haste",  name = "Haste",   desc = "-12% weapon cooldown",
      apply = function() World.stat.cooldown = World.stat.cooldown * 0.88 end },
    { id = "swift",  name = "Swift",   desc = "+10% move speed",
      apply = function() World.stat.speed = World.stat.speed + 0.10; player.speedMul = World.stat.speed end },
    { id = "magnet", name = "Magnet",  desc = "+50% pickup range",
      apply = function() World.stat.magnet = World.stat.magnet * 1.5 end },
    { id = "vital",  name = "Vitality", desc = "+25 max HP and heal 40",
      apply = function() player.maxHp = player.maxHp + 25; player.hp = math.min(player.maxHp, player.hp + 40) end },
    { id = "regen",  name = "Regeneration", desc = "+1 HP per second",
      apply = function() World.stat.regen = World.stat.regen + 1 end },
}

local function upgradeLabel(u)
    if u.weapon then
        local lvl = u.level()
        if lvl == 0 then return u.name .. "  NEW" end
        return u.name .. "  Lv " .. lvl .. " > " .. (lvl + 1)
    end
    return u.name
end

local function rollChoices()
    local pool = {}
    for _, u in ipairs(UPGRADES) do
        if not u.max or u.level() < u.max then pool[#pool + 1] = u end
    end
    local out = {}
    for _ = 1, math.min(3, #pool) do
        local i = love.math.random(#pool)
        out[#out + 1] = table.remove(pool, i)
    end
    return out
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------
local function loadBest()
    local ok, data = pcall(love.filesystem.read, "best.txt")
    return (ok and tonumber(data)) or 0
end

local function saveBest(t)
    pcall(love.filesystem.write, "best.txt", tostring(math.floor(t)))
end

function World.reset()
    World.enemies, World.shots, World.gems, World.texts, World.rings = {}, {}, {}, {}, {}
    World.time, World.kills = 0, 0
    World.spawnTimer = 0.5
    World.level, World.xp, World.xpNext, World.pending = 1, 0, 5, 0
    World.choices = nil
    World.over = false
    World.best = loadBest()
    World.newBest = false
    World.w = {
        bolt  = { lvl = 1, t = 0 },
        orbit = { lvl = 0, angle = 0 },
        nova  = { lvl = 0, t = 0 },
    }
    World.stat = { damage = 1, magnet = 90, cooldown = 1, speed = 1, regen = 0 }
    World.cam = { x = 0, y = 0 }
    World.shake = 0

    player.x, player.y = 0, 0
    player.maxHp, player.hp = 100, 100
    player.invuln = 0
    player.speedMul = 1
    player.jumpCd = 0
end

---------------------------------------------------------------------------
-- Enemies
---------------------------------------------------------------------------
local function spawnEnemy()
    local r, t = love.math.random(), World.time
    local kind = "slime"
    if t > 150 and r < 0.08 then kind = "brute"
    elseif t > 45 and r < 0.35 then kind = "bat" end

    local def = TYPES[kind]
    local a = love.math.random() * math.pi * 2
    local scale = 1 + t / 100
    World.enemies[#World.enemies + 1] = {
        kind = kind, def = def,
        x = player.x + math.cos(a) * 660,
        y = player.y + math.sin(a) * 660,
        hp = def.hp * scale, r = def.r, flash = 0, orbitCd = 0,
        wob = love.math.random() * 6,
    }
end

local function addText(x, y, txt, color)
    if #World.texts > 80 then return end
    World.texts[#World.texts + 1] = { x = x, y = y, txt = txt, t = 0.6, color = color }
end

local function damageEnemy(e, dmg)
    dmg = dmg * World.stat.damage
    e.hp = e.hp - dmg
    e.flash = 0.1
    addText(e.x, e.y - e.r, tostring(math.floor(dmg)))
    if e.hp <= 0 and not e.dead then
        e.dead = true
        World.kills = World.kills + 1
        World.gems[#World.gems + 1] = { x = e.x, y = e.y, v = e.def.xp }
    end
end

local function nearestEnemy(range)
    local best, bd = nil, range
    for _, e in ipairs(World.enemies) do
        if not e.dead then
            local d = dist(e.x, e.y, player.x, player.y)
            if d < bd then best, bd = e, d end
        end
    end
    return best
end

---------------------------------------------------------------------------
-- Weapons
---------------------------------------------------------------------------
local function updateBolt(dt)
    local b = World.w.bolt
    b.t = b.t - dt
    if b.t > 0 then return end
    local target = nearestEnemy(520)
    if not target then return end
    b.t = 0.85 * World.stat.cooldown

    local base = math.atan2(target.y - player.y, target.x - player.x)
    local n = b.lvl
    local spread = 0.18
    for i = 1, n do
        local a = base + (i - (n + 1) / 2) * spread
        World.shots[#World.shots + 1] = {
            x = player.x, y = player.y,
            vx = math.cos(a) * 520, vy = math.sin(a) * 520,
            dmg = 8 + b.lvl * 2, pierce = 1 + math.floor(b.lvl / 3),
            life = 1.4, hit = {},
        }
    end
end

local function updateShots(dt)
    for i = #World.shots, 1, -1 do
        local s = World.shots[i]
        s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
        s.life = s.life - dt
        if s.life > 0 then
            for _, e in ipairs(World.enemies) do
                if not e.dead and not s.hit[e] and dist(s.x, s.y, e.x, e.y) < e.r + 6 then
                    s.hit[e] = true
                    damageEnemy(e, s.dmg)
                    s.pierce = s.pierce - 1
                    if s.pierce <= 0 then s.life = 0; break end
                end
            end
        end
        if s.life <= 0 then table.remove(World.shots, i) end
    end
end

local function orbPositions()
    local o = World.w.orbit
    local out = {}
    if o.lvl == 0 then return out end
    local n = o.lvl + 1
    local radius = 75 + o.lvl * 4
    for i = 1, n do
        local a = o.angle + (i - 1) * math.pi * 2 / n
        out[i] = { x = player.x + math.cos(a) * radius, y = player.y + math.sin(a) * radius }
    end
    return out
end

local function updateOrbit(dt)
    local o = World.w.orbit
    if o.lvl == 0 then return end
    o.angle = o.angle + dt * (2.2 + o.lvl * 0.2)
    local dmg = 6 + o.lvl * 2
    for _, p in ipairs(orbPositions()) do
        for _, e in ipairs(World.enemies) do
            if not e.dead and e.orbitCd <= 0 and dist(p.x, p.y, e.x, e.y) < e.r + 12 then
                e.orbitCd = 0.4
                damageEnemy(e, dmg)
            end
        end
    end
end

local function updateNova(dt)
    local n = World.w.nova
    if n.lvl == 0 then return end
    n.t = n.t - dt
    if n.t > 0 then return end
    n.t = 3.2 * World.stat.cooldown
    local radius = 110 + n.lvl * 18
    local dmg = 14 + n.lvl * 5
    World.rings[#World.rings + 1] = { x = player.x, y = player.y, r = 10, max = radius, t = 0.35 }
    for _, e in ipairs(World.enemies) do
        if not e.dead and dist(e.x, e.y, player.x, player.y) < radius + e.r then
            damageEnemy(e, dmg)
            local d = math.max(1, dist(e.x, e.y, player.x, player.y))
            e.x = e.x + (e.x - player.x) / d * 40
            e.y = e.y + (e.y - player.y) / d * 40
        end
    end
end

---------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------
local function gainXp(v)
    World.xp = World.xp + v
    while World.xp >= World.xpNext do
        World.xp = World.xp - World.xpNext
        World.level = World.level + 1
        World.xpNext = math.floor(World.xpNext * 1.3 + 3)
        World.pending = World.pending + 1
    end
end

local function die()
    World.over = true
    if World.time > World.best then
        World.best = World.time
        World.newBest = true
        saveBest(World.time)
    end
end

function World.update(dt)
    if World.over or World.choices then return end
    dt = math.min(dt, 1 / 20)

    World.time = World.time + dt
    player.update(dt)
    player.invuln = math.max(0, player.invuln - dt)
    player.hp = math.min(player.maxHp, player.hp + World.stat.regen * dt)
    World.shake = math.max(0, World.shake - dt * 30)

    -- camera
    local c = World.cam
    c.x = c.x + (player.x - c.x) * math.min(1, dt * 8)
    c.y = c.y + (player.y - c.y) * math.min(1, dt * 8)

    -- spawning
    World.spawnTimer = World.spawnTimer - dt
    if World.spawnTimer <= 0 then
        World.spawnTimer = math.max(0.15, 0.8 - World.time * 0.004)
        local n = 1 + math.floor(World.time / 90)
        for _ = 1, n do
            if #World.enemies < 400 then spawnEnemy() end
        end
    end

    -- enemies
    for _, e in ipairs(World.enemies) do
        e.flash = math.max(0, e.flash - dt)
        e.orbitCd = math.max(0, e.orbitCd - dt)
        local dx, dy = player.x - e.x, player.y - e.y
        local d = math.max(1, math.sqrt(dx * dx + dy * dy))
        e.x = e.x + dx / d * e.def.speed * dt
        e.y = e.y + dy / d * e.def.speed * dt
    end

    -- weapons
    updateBolt(dt)
    updateShots(dt)
    updateOrbit(dt)
    updateNova(dt)

    -- contact damage (jumping = dodge with i-frames)
    if player.invuln <= 0 and not player.isJumping then
        for _, e in ipairs(World.enemies) do
            if not e.dead and dist(e.x, e.y, player.x, player.y) < e.r + PLAYER_R then
                player.hp = player.hp - e.def.dmg
                player.invuln = 0.7
                World.shake = 8
                break
            end
        end
    end

    -- gems
    for i = #World.gems, 1, -1 do
        local g = World.gems[i]
        local d = dist(g.x, g.y, player.x, player.y)
        if d < World.stat.magnet then
            g.x = g.x + (player.x - g.x) / d * 420 * dt
            g.y = g.y + (player.y - g.y) / d * 420 * dt
        end
        if d < 14 then
            gainXp(g.v)
            table.remove(World.gems, i)
        end
    end

    -- cleanup dead enemies
    for i = #World.enemies, 1, -1 do
        if World.enemies[i].dead then table.remove(World.enemies, i) end
    end

    -- fx
    for i = #World.texts, 1, -1 do
        local t = World.texts[i]
        t.t = t.t - dt
        t.y = t.y - 35 * dt
        if t.t <= 0 then table.remove(World.texts, i) end
    end
    for i = #World.rings, 1, -1 do
        local r = World.rings[i]
        r.t = r.t - dt
        if r.t <= 0 then table.remove(World.rings, i) end
    end

    if player.hp <= 0 then die() end

    if World.pending > 0 and not World.over then
        World.pending = World.pending - 1
        World.choices = rollChoices()
    end
end

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------
local function pick(i)
    local u = World.choices and World.choices[i]
    if not u then return end
    u.apply()
    World.choices = nil
end

function World.keypressed(key)
    if World.choices then
        local n = tonumber(key)
        if n then pick(n) end
    elseif World.over and key == "r" then
        World.reset()
    end
end

function World.mousepressed(x, y)
    if World.choices then
        for i = 1, #World.choices do
            local cx = 50 + (i - 1) * 310
            if x >= cx and x <= cx + 280 and y >= 280 and y <= 480 then pick(i) end
        end
    elseif World.over then
        World.reset()
    end
end

---------------------------------------------------------------------------
-- Draw
---------------------------------------------------------------------------
local function drawBackground()
    local x0 = math.floor((World.cam.x - W / 2) / TILE) - 1
    local y0 = math.floor((World.cam.y - H / 2) / TILE) - 1
    for tx = x0, x0 + math.ceil(W / TILE) + 2 do
        for ty = y0, y0 + math.ceil(H / TILE) + 2 do
            local v = (tx + ty) % 2 == 0 and 0.16 or 0.19
            -- cheap deterministic grass speckle
            local h = (tx * 73856093 + ty * 19349663) % 11
            if h == 0 then v = v + 0.03 end
            lg.setColor(v * 0.7, v * 1.15, v * 0.7)
            lg.rectangle("fill", tx * TILE, ty * TILE, TILE, TILE)
        end
    end
end

local function drawEnemy(e)
    local c = e.def.color
    if e.flash > 0 then lg.setColor(1, 1, 1) else lg.setColor(c[1], c[2], c[3]) end
    local bob = math.sin(World.time * 8 + e.wob) * 2
    if e.kind == "slime" then
        lg.ellipse("fill", e.x, e.y + bob, e.r, e.r * 0.85)
    elseif e.kind == "bat" then
        local f = math.sin(World.time * 20 + e.wob) * 5
        lg.polygon("fill", e.x - e.r - 4, e.y - f, e.x, e.y + 4, e.x + e.r + 4, e.y - f, e.x, e.y - 6)
    else
        lg.rectangle("fill", e.x - e.r, e.y - e.r + bob, e.r * 2, e.r * 2, 6, 6)
    end
    lg.setColor(0, 0, 0)
    lg.circle("fill", e.x - e.r * 0.35, e.y - e.r * 0.2 + bob, 2.5)
    lg.circle("fill", e.x + e.r * 0.35, e.y - e.r * 0.2 + bob, 2.5)
end

local function bar(x, y, w, h, frac, r, g, b)
    lg.setColor(0, 0, 0, 0.6)
    lg.rectangle("fill", x - 2, y - 2, w + 4, h + 4)
    lg.setColor(r, g, b)
    lg.rectangle("fill", x, y, w * math.max(0, math.min(1, frac)), h)
end

local function fmtTime(t)
    return string.format("%02d:%02d", math.floor(t / 60), math.floor(t % 60))
end

local function drawHud(font)
    lg.setFont(font)
    bar(0, 0, W, 14, World.xp / World.xpNext, 0.35, 0.6, 1)
    bar(20, 30, 220, 18, player.hp / player.maxHp, 0.9, 0.2, 0.25)
    lg.setColor(1, 1, 1)
    lg.print(math.ceil(player.hp) .. "/" .. player.maxHp, 28, 29)
    lg.printf(fmtTime(World.time), 0, 24, W, "center")
    lg.printf("LV " .. World.level, 0, 24, W - 20, "right")
    lg.printf("Kills " .. World.kills, 0, 54, W - 20, "right")
    local cd = player.jumpCd or 0
    lg.setColor(1, 1, 1, cd > 0 and 0.4 or 1)
    lg.print(cd > 0 and "Dodge..." or "SPACE: Dodge", 20, H - 36)
end

local function drawChoices(font)
    lg.setColor(0, 0, 0, 0.7)
    lg.rectangle("fill", 0, 0, W, H)
    lg.setFont(font)
    lg.setColor(1, 0.9, 0.3)
    lg.printf("LEVEL UP!", 0, 190, W, "center")
    for i, u in ipairs(World.choices) do
        local cx = 50 + (i - 1) * 310
        lg.setColor(0.12, 0.14, 0.22)
        lg.rectangle("fill", cx, 280, 280, 200, 10, 10)
        lg.setColor(0.5, 0.7, 1)
        lg.rectangle("line", cx, 280, 280, 200, 10, 10)
        lg.setColor(1, 1, 1)
        lg.printf("[" .. i .. "]", cx, 292, 280, "center")
        lg.printf(upgradeLabel(u), cx + 12, 340, 256, "center")
        lg.setColor(0.75, 0.8, 0.9)
        lg.printf(u.desc, cx + 12, 410, 256, "center")
    end
end

local function drawGameOver(font)
    lg.setColor(0, 0, 0, 0.75)
    lg.rectangle("fill", 0, 0, W, H)
    lg.setFont(font)
    lg.setColor(1, 0.3, 0.3)
    lg.printf("YOU DIED", 0, 250, W, "center")
    lg.setColor(1, 1, 1)
    lg.printf("Survived " .. fmtTime(World.time) .. "   Kills " .. World.kills .. "   Level " .. World.level, 0, 320, W, "center")
    lg.printf((World.newBest and "NEW BEST! " or "Best ") .. fmtTime(World.best), 0, 360, W, "center")
    lg.printf("Press R or click to retry", 0, 440, W, "center")
end

function World.draw(font)
    lg.push()
    local sx = World.shake > 0 and love.math.random(-World.shake, World.shake) or 0
    local sy = World.shake > 0 and love.math.random(-World.shake, World.shake) or 0
    lg.translate(math.floor(W / 2 - World.cam.x + sx), math.floor(H / 2 - World.cam.y + sy))

    drawBackground()

    for _, g in ipairs(World.gems) do
        lg.setColor(0.4, 0.8, 1)
        lg.polygon("fill", g.x, g.y - 6, g.x + 5, g.y, g.x, g.y + 6, g.x - 5, g.y)
    end

    for _, e in ipairs(World.enemies) do drawEnemy(e) end

    -- shadow + player
    lg.setColor(0, 0, 0, 0.3)
    lg.ellipse("fill", player.x, player.y + 38, 24, 8)
    local blink = (player.invuln > 0 and math.floor(World.time * 20) % 2 == 0) and 0.4 or 1
    lg.setColor(1, 1, 1, blink)
    player.draw()

    for _, p in ipairs(orbPositions()) do
        lg.setColor(1, 0.65, 0.2)
        lg.circle("fill", p.x, p.y, 10)
        lg.setColor(1, 0.95, 0.6)
        lg.circle("fill", p.x, p.y, 5)
    end

    for _, s in ipairs(World.shots) do
        lg.setColor(0.6, 0.9, 1)
        lg.circle("fill", s.x, s.y, 6)
        lg.setColor(1, 1, 1)
        lg.circle("fill", s.x, s.y, 3)
    end

    for _, r in ipairs(World.rings) do
        local k = 1 - r.t / 0.35
        lg.setColor(1, 0.9, 0.5, 1 - k)
        lg.setLineWidth(4)
        lg.circle("line", r.x, r.y, r.r + (r.max - r.r) * k)
        lg.setLineWidth(1)
    end

    lg.setFont(font)
    for _, t in ipairs(World.texts) do
        lg.setColor(1, 1, 0.6, math.min(1, t.t * 3))
        lg.print(t.txt, t.x - 8, t.y)
    end

    lg.pop()

    lg.setColor(1, 1, 1)
    drawHud(font)
    if World.choices then drawChoices(font) end
    if World.over then drawGameOver(font) end
end

return World
