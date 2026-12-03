-- Gameplay simulation and world rendering.
local World = {}

local Audio = require('src/Audio')
local Defs  = require('src/Defs')
local Save  = require('src/Save')
local bit   = require('bit')

local lg = love.graphics
local A = {}
local W, H = 1000, 760
local TILE = 64
local TILE_SCALE = TILE / 32
local PLAYER_R = 16
local TREE_R = 15

World.CHARS = Defs.CHARS
World.cam = { x = 0, y = 0 }

local TYPES = {
    slime  = { sprite = 'slime',  scale = 3, fps = 7,  hp = 12, speed = 62,  dmg = 8,  r = 14, xp = 1, coin = 0.05, color = { 0.30, 0.85, 0.40 } },
    bat    = { sprite = 'bat',    scale = 3, fps = 14, hp = 6,  speed = 135, dmg = 5,  r = 10, xp = 1, coin = 0.05, color = { 0.70, 0.45, 0.95 } },
    archer = { sprite = 'archer', scale = 3, fps = 4,  hp = 14, speed = 55,  dmg = 5,  r = 14, xp = 2, coin = 0.10, color = { 0.92, 0.90, 0.82 }, ranged = true },
    boar   = { sprite = 'boar',   scale = 3, fps = 10, hp = 34, speed = 70,  dmg = 14, r = 22, xp = 3, coin = 0.12, color = { 0.60, 0.38, 0.24 }, charger = true },
    brute  = { sprite = 'brute',  scale = 3, fps = 5,  hp = 70, speed = 48,  dmg = 18, r = 26, xp = 6, coin = 0.20, color = { 0.90, 0.30, 0.30 } },
}
local BOSS = { sprite = 'brute', scale = 6, fps = 4, hp = 350, speed = 52, dmg = 28, r = 52, xp = 6,
               color = { 0.7, 0.3, 0.9 } }

World.WIN_TIME = 900
World.WIN_BONUS = 250

local function dmgScale() return 1 + math.min(2, World.time / 480) end

local function dist(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

local function hash(x, y)
    local h = bit.band(bit.bxor(x * 73856093, y * 19349663), 0x7fffffff)
    h = (h * 48271) % 2147483647
    h = bit.bxor(h, bit.rshift(h, 16))
    return bit.band(h, 0x7fffffff)
end

---------------------------------------------------------------------------
-- Assets
---------------------------------------------------------------------------
local function sheet(path, fw, fh)
    local img = lg.newImage(path)
    img:setFilter("nearest", "nearest")
    local quads = {}
    for i = 0, math.floor(img:getWidth() / fw) - 1 do
        quads[#quads + 1] = lg.newQuad(i * fw, 0, fw, fh, img:getDimensions())
    end
    return { img = img, quads = quads, fw = fw, fh = fh }
end

local function frame(s, i, x, y, rot, sx, sy, oy)
    local q = s.quads[i % #s.quads + 1]
    lg.draw(s.img, q, x, y, rot or 0, sx or 1, sy or sx or 1, s.fw / 2, oy or s.fh / 2)
end

function World.loadAssets()
    Audio.load()
    A.slime  = sheet("sprites/enemies/slime.png", 16, 16)
    A.bat    = sheet("sprites/enemies/bat.png", 18, 16)
    A.brute  = sheet("sprites/enemies/brute.png", 26, 26)
    A.archer = sheet("sprites/enemies/archer.png", 18, 20)
    A.boar   = sheet("sprites/enemies/boar.png", 28, 20)
    A.gem    = sheet("sprites/fx/gem.png", 10, 10)
    A.gemBig = sheet("sprites/fx/gem_big.png", 14, 14)
    A.bolt   = sheet("sprites/fx/bolt.png", 20, 10)
    A.orb    = sheet("sprites/fx/orb.png", 16, 16)
    A.coin   = sheet("sprites/fx/coin.png", 12, 12)
    A.heart  = sheet("sprites/fx/heart.png", 14, 14)
    A.magnet = sheet("sprites/fx/magnet.png", 14, 14)
    A.leaf   = sheet("sprites/fx/leaf.png", 16, 16)
    A.arrow  = sheet("sprites/fx/arrow.png", 14, 7)
    A.tree   = sheet("sprites/world/tree.png", 32, 40)
    A.ground = sheet("sprites/world/ground.png", 32, 32)
    A.decor  = sheet("sprites/world/decor.png", 16, 16)
    A.vignette = lg.newImage("sprites/world/vignette.png")
    A.vignette:setFilter("linear", "linear")
end

---------------------------------------------------------------------------
-- Trees (static obstacles, generated from the tile hash)
---------------------------------------------------------------------------
local treeCache = {}

local function treeAt(tx, ty)
    local key = (tx + 50000) * 100000 + (ty + 50000)
    local c = treeCache[key]
    if c ~= nil then return c or nil end
    local h = hash(tx + 313, ty - 707)
    if h % 100 < 3 and (tx * tx + ty * ty) > 9 then
        c = { x = tx * TILE + 14 + bit.rshift(h, 9) % 36, y = ty * TILE + 14 + bit.rshift(h, 15) % 36 }
    else
        c = false
    end
    treeCache[key] = c
    return c or nil
end

local function pushOut(x, y, r)
    local tx, ty = math.floor(x / TILE), math.floor(y / TILE)
    for i = tx - 1, tx + 1 do
        for j = ty - 1, ty + 1 do
            local t = treeAt(i, j)
            if t then
                local dx, dy = x - t.x, y - t.y
                local d = math.sqrt(dx * dx + dy * dy)
                local minD = r + TREE_R
                if d < minD then
                    if d < 0.01 then dx, dy, d = 1, 0, 1 end
                    x = t.x + dx / d * minD
                    y = t.y + dy / d * minD
                end
            end
        end
    end
    return x, y
end

---------------------------------------------------------------------------
-- Upgrades offered on level-up
---------------------------------------------------------------------------
local function ownedWeapons()
    local n = 0
    for _, id in ipairs(Defs.WEAPON_ORDER) do
        if World.w[id].lvl > 0 then n = n + 1 end
    end
    return n
end

local function bump(id)
    local w = World.w[id]
    local def = Defs.WEAPONS[id]
    w.lvl = w.lvl + 1
    if w.lvl >= def.max and not World.evolved[id] then
        World.evolved[id] = true
        World.banner = { txt = def.evo .. " EVOLVED!", t = 2.8 }
        Audio.play('revive', 0.8)
    end
end

local STAT_UPGRADES = {
    { id = "power",  name = "Power",        icon = "power",  desc = "+15% damage",
      apply = function() World.stat.damage = World.stat.damage + 0.15 end },
    { id = "haste",  name = "Haste",        icon = "haste",  desc = "-12% weapon cooldown",
      apply = function() World.stat.cooldown = World.stat.cooldown * 0.88 end },
    { id = "swift",  name = "Swift",        icon = "swift",  desc = "+10% move speed",
      apply = function() World.stat.speed = World.stat.speed + 0.10; player.speedMul = World.stat.speed end },
    { id = "magnet", name = "Magnet",       icon = "magnet", desc = "+50% pickup range",
      apply = function() World.stat.magnet = World.stat.magnet * 1.5 end },
    { id = "vital",  name = "Vitality",     icon = "vital",  desc = "+25 max HP and heal 40",
      apply = function() player.maxHp = player.maxHp + 25; player.hp = math.min(player.maxHp, player.hp + 40) end },
    { id = "regen",  name = "Regeneration", icon = "regen",  desc = "+1 HP per second",
      apply = function() World.stat.regen = World.stat.regen + 1 end },
}

local function buildPool()
    local pool = {}
    local full = ownedWeapons() >= Defs.MAX_WEAPONS
    for _, id in ipairs(Defs.WEAPON_ORDER) do
        local def, w = Defs.WEAPONS[id], World.w[id]
        if w.lvl < def.max and (w.lvl > 0 or not full) then
            pool[#pool + 1] = {
                id = id, weapon = true, name = def.name, icon = def.icon, desc = def.desc,
                level = w.lvl, max = def.max, apply = function() bump(id) end,
            }
        end
    end
    for _, u in ipairs(STAT_UPGRADES) do pool[#pool + 1] = u end
    return pool
end

local function rollChoices()
    local pool = buildPool()
    local out = {}
    -- guarantee variety: favour a weapon slot when the player has room
    for _ = 1, math.min(3, #pool) do
        out[#out + 1] = table.remove(pool, love.math.random(#pool))
    end
    return out
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------
function World.getBest(id) return Save.best(id) end

function World.reset(char)
    World.char = char or World.char or World.CHARS[1]
    local c = World.char
    local set = World.sets and World.sets[c.id]
    if set then
        player.sprites, player.animations = set.sprites, set.anims
        player.spriteSheet, player.animation = set.sprites.idle, set.anims.down
    end

    World.enemies, World.shots, World.gems, World.texts, World.rings = {}, {}, {}, {}, {}
    World.parts, World.pickups, World.eshots, World.boomers, World.bolts = {}, {}, {}, {}, {}
    treeCache = {}
    World.chain, World.chainT = 0, 0
    World.time, World.kills, World.coins = 0, 0, 0
    World.spawnTimer = 0.5
    World.level, World.xp, World.xpNext, World.pending = 1, 0, 5, 0
    World.choices = nil
    World.over = false
    World.summary = nil
    World.evolved, World.banner, World.boss, World.paused = {}, nil, nil, false
    World.won, World.victory, World.banked = false, false, false
    World.nextBoss = 150
    World.newBest = false
    World.w = {
        bolt      = { lvl = c.start == 'bolt' and 1 or 0, t = 0 },
        orbit     = { lvl = c.start == 'orbit' and 1 or 0, angle = 0 },
        nova      = { lvl = c.start == 'nova' and 1 or 0, t = 0 },
        lightning = { lvl = c.start == 'lightning' and 1 or 0, t = 0.5 },
        boomerang = { lvl = c.start == 'boomerang' and 1 or 0, t = 0 },
    }

    -- permanent (shop) upgrades
    local lv = Save.level
    World.stat = {
        damage = c.dmg + 0.06 * lv("might"),
        magnet = 90 * (1 + 0.15 * lv("magnetism")),
        cooldown = 1,
        speed = c.speed * (1 + 0.04 * lv("swiftness")),
        regen = 0,
        xpMul = 1 + 0.08 * lv("wisdom"),
        coinMul = 1 + 0.10 * lv("greed"),
    }
    World.revives = lv("revive")
    World.cam = { x = 0, y = 0 }
    World.shake = 0

    player.x, player.y = 0, 0
    player.maxHp = math.floor(c.hp * (1 + 0.10 * lv("vitality")))
    player.hp = player.maxHp
    player.invuln = 0
    player.speedMul = World.stat.speed
    player.jumpCd = 0

    Audio.setMusicVolume(1)
    Audio.playMusic()
end

---------------------------------------------------------------------------
-- FX helpers
---------------------------------------------------------------------------
local function addText(x, y, txt, color)
    if #World.texts > 80 then return end
    World.texts[#World.texts + 1] = { x = x, y = y, txt = txt, t = 0.6, color = color }
end

local function burst(x, y, color, n, speed)
    for _ = 1, n do
        if #World.parts > 300 then return end
        local a, v = love.math.random() * math.pi * 2, speed * (0.4 + love.math.random() * 0.8)
        World.parts[#World.parts + 1] = {
            x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v,
            t = 0.35 + love.math.random() * 0.25, max = 0.6, color = color,
            size = 2 + love.math.random(0, 2),
        }
    end
end

local gainXp

local function dropPickup(kind, x, y, v)
    if #World.pickups > 120 then return end
    World.pickups[#World.pickups + 1] = { kind = kind, x = x, y = y, v = v or 1, t = 0 }
end

---------------------------------------------------------------------------
-- Enemies
---------------------------------------------------------------------------
local function pickKind(t)
    local w = { slime = math.max(30, 100 - t * 0.4) }
    if t > 40 then w.bat = math.min(35, (t - 40) * 0.8) end
    if t > 80 then w.archer = math.min(14, (t - 80) * 0.25) end
    if t > 110 then w.boar = math.min(16, (t - 110) * 0.3) end
    if t > 150 then w.brute = math.min(10, (t - 150) * 0.15) end
    local total = 0
    for _, v in pairs(w) do total = total + v end
    local r = love.math.random() * total
    for k, v in pairs(w) do
        r = r - v
        if r <= 0 then return k end
    end
    return "slime"
end

local function spawnEnemy()
    local t = World.time
    local kind = pickKind(t)
    local def = TYPES[kind]
    local a = love.math.random() * math.pi * 2
    local scale = 1 + t / 100
    local e = {
        kind = kind, def = def,
        x = player.x + math.cos(a) * 660,
        y = player.y + math.sin(a) * 660,
        hp = def.hp * scale, r = def.r, flash = 0, orbitCd = 0,
        wob = love.math.random() * 6, face = 1,
        shoot = 1 + love.math.random() * 2, state = "chase", st = 0, cd = 1 + love.math.random() * 2,
    }
    local eliteChance = t > 150 and math.min(0.08, 0.02 + (t - 150) / 9000) or 0
    if love.math.random() < eliteChance then
        e.elite = true
        e.hp = e.hp * 4
        e.r = e.r * 1.3
    end
    World.enemies[#World.enemies + 1] = e
end

local function spawnBoss()
    local a = love.math.random() * math.pi * 2
    local hp = BOSS.hp * (1 + World.time / 100)
    local e = {
        kind = "brute", def = BOSS, boss = true, hp = hp, maxHp = hp, r = BOSS.r,
        x = player.x + math.cos(a) * 560, y = player.y + math.sin(a) * 560,
        flash = 0, orbitCd = 0, wob = 0, face = 1, state = "chase", st = 0, cd = 0, shoot = 0,
    }
    World.enemies[#World.enemies + 1] = e
    World.boss = e
    World.banner = { txt = "A BOSS APPEARS!", t = 2.8 }
    Audio.play('nova', 1)
    World.shake = 10
end

local function onKill(e)
    World.kills = World.kills + 1
    burst(e.x, e.y, e.def.color, 9, 170)
    Audio.play('kill', 0.9)
    if e.boss then
        for i = 1, 6 do
            local a = i * math.pi / 3
            World.gems[#World.gems + 1] = { x = e.x + math.cos(a) * 40, y = e.y + math.sin(a) * 40, v = 6 }
        end
        for i = 1, 5 do
            dropPickup("coin", e.x + (i - 3) * 22, e.y + 50, 5)
        end
        dropPickup("heart", e.x, e.y - 40)
        player.hp = math.min(player.maxHp, player.hp + 30)
        World.banner = { txt = "BOSS DEFEATED!", t = 2.5 }
        World.boss = nil
        burst(e.x, e.y, e.def.color, 40, 320)
        World.shake = 12
        return
    end
    if #World.gems >= 300 then
        gainXp(e.def.xp)
    else
        World.gems[#World.gems + 1] = { x = e.x, y = e.y, v = e.def.xp }
    end
    local r = love.math.random()
    if e.elite then
        dropPickup("coin", e.x, e.y, 5)
        dropPickup("heart", e.x + 20, e.y)
        World.banner = World.banner or { txt = "ELITE SLAIN!", t = 1.2 }
    elseif r < e.def.coin then
        dropPickup("coin", e.x, e.y, 1)
    elseif r < e.def.coin + 0.012 then
        dropPickup("heart", e.x, e.y)
    elseif r < e.def.coin + 0.018 then
        dropPickup("magnet", e.x, e.y)
    end
end

local function damageEnemy(e, dmg)
    if e.dead then return end
    dmg = dmg * World.stat.damage
    e.hp = e.hp - dmg
    e.flash = 0.1
    addText(e.x, e.y - e.r, tostring(math.floor(dmg)))
    burst(e.x, e.y, { 1, 1, 1 }, 2, 90)
    Audio.play('hit', 0.7)
    if e.hp <= 0 then
        e.dead = true
        onKill(e)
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

local function hurtPlayer(dmg)
    if player.invuln > 0 or player.isJumping or World.over then return false end
    player.hp = player.hp - dmg
    player.invuln = 0.7
    World.shake = 8
    Audio.play('hurt', 1)
    burst(player.x, player.y, { 1, 0.3, 0.3 }, 10, 200)
    return true
end

local function updateEnemy(e, dt)
    e.flash = math.max(0, e.flash - dt)
    e.orbitCd = math.max(0, e.orbitCd - dt)
    local def = e.def
    local dx, dy = player.x - e.x, player.y - e.y
    local d = math.max(1, math.sqrt(dx * dx + dy * dy))
    local ux, uy = dx / d, dy / d
    if math.abs(dx) > 2 then e.face = dx > 0 and 1 or -1 end
    local sp = def.speed * (1 + math.min(0.35, World.time / 1500))

    if def.ranged then
        local mx, my = 0, 0
        if d > 280 then mx, my = ux, uy
        elseif d < 200 then mx, my = -ux * 0.8, -uy * 0.8
        else mx, my = -uy * 0.5, ux * 0.5 end
        e.x, e.y = e.x + mx * sp * dt, e.y + my * sp * dt
        e.shoot = e.shoot - dt
        if e.shoot <= 0 and d < 520 then
            e.shoot = 2.8 + love.math.random() * 1.0
            World.eshots[#World.eshots + 1] = {
                x = e.x, y = e.y, vx = ux * 230, vy = uy * 230, ang = math.atan2(uy, ux), life = 3, dmg = 7 * dmgScale(),
            }
            Audio.play('shoot', 0.4, 0.7)
        end
    elseif def.charger then
        e.cd = e.cd - dt
        if e.state == "chase" then
            e.x, e.y = e.x + ux * sp * dt, e.y + uy * sp * dt
            if e.cd <= 0 and d < 340 then e.state, e.st = "wind", 0.6; e.dx, e.dy = ux, uy end
        elseif e.state == "wind" then
            e.st = e.st - dt
            e.dx, e.dy = ux, uy
            if e.st <= 0 then e.state, e.st = "dash", 0.7 end
        else
            e.st = e.st - dt
            e.x, e.y = e.x + e.dx * 430 * dt, e.y + e.dy * 430 * dt
            if e.st <= 0 then e.state, e.cd = "chase", 2.5 + love.math.random() end
        end
    else
        e.x, e.y = e.x + ux * sp * dt, e.y + uy * sp * dt
    end
    e.x, e.y = pushOut(e.x, e.y, e.r * 0.6)
end

---------------------------------------------------------------------------
-- Weapons
---------------------------------------------------------------------------
local function updateBolt(dt)
    local b = World.w.bolt
    if b.lvl == 0 then return end
    b.t = b.t - dt
    if b.t > 0 then return end
    local target = nearestEnemy(520)
    if not target then return end
    b.t = 0.6 * World.stat.cooldown
    Audio.play('shoot', 0.8)

    local base = math.atan2(target.y - player.y, target.x - player.x)
    local evo = World.evolved.bolt
    local n = b.lvl + (evo and 2 or 0)
    for i = 1, n do
        local a = base + (i - (n + 1) / 2) * 0.18
        World.shots[#World.shots + 1] = {
            x = player.x, y = player.y, vx = math.cos(a) * 520, vy = math.sin(a) * 520,
            ang = a, dmg = (10 + b.lvl * 3) * (evo and 1.5 or 1),
            pierce = evo and 99 or (2 + math.floor(b.lvl / 3)), life = 1.4, hit = {},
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
    local evo = World.evolved.orbit
    local n = o.lvl + 2 + (evo and 2 or 0)
    local radius = 85 + o.lvl * 4 + (evo and 25 or 0)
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
    local dmg = (10 + o.lvl * 3) * (World.evolved.orbit and 1.5 or 1)
    for _, p in ipairs(orbPositions()) do
        for _, e in ipairs(World.enemies) do
            if not e.dead and e.orbitCd <= 0 and dist(p.x, p.y, e.x, e.y) < e.r + 16 then
                e.orbitCd = 0.3
                damageEnemy(e, dmg)
            end
        end
    end
end

local function novaBlast(radius, dmg)
    Audio.play('nova', 1)
    World.shake = math.max(World.shake, 5)
    World.rings[#World.rings + 1] = { x = player.x, y = player.y, r = 10, max = radius, t = 0.35 }
    for _, e in ipairs(World.enemies) do
        if not e.dead and dist(e.x, e.y, player.x, player.y) < radius + e.r then
            damageEnemy(e, dmg)
            if not e.boss then
                local d = math.max(1, dist(e.x, e.y, player.x, player.y))
                e.x = e.x + (e.x - player.x) / d * 40
                e.y = e.y + (e.y - player.y) / d * 40
            end
        end
    end
    -- nova also clears hostile arrows
    for i = #World.eshots, 1, -1 do
        if dist(World.eshots[i].x, World.eshots[i].y, player.x, player.y) < radius then
            table.remove(World.eshots, i)
        end
    end
end

local function updateNova(dt)
    local n = World.w.nova
    if n.lvl == 0 then return end
    local radius, dmg = 110 + n.lvl * 18, 14 + n.lvl * 5
    if n.second then
        n.second = n.second - dt
        if n.second <= 0 then n.second = nil; novaBlast(radius, dmg) end
    end
    n.t = n.t - dt
    if n.t > 0 then return end
    n.t = 3.2 * World.stat.cooldown
    novaBlast(radius, dmg)
    if World.evolved.nova then n.second = 0.35 end
end

local function strike(x, y, radius, dmg)
    World.bolts[#World.bolts + 1] = { x = x, y = y, t = 0.32, seed = love.math.random(1000), r = radius }
    Audio.play('zap', 0.8)
    World.shake = math.max(World.shake, 3)
    for _, e in ipairs(World.enemies) do
        if not e.dead and dist(e.x, e.y, x, y) < radius + e.r then damageEnemy(e, dmg) end
    end
end

local function updateLightning(dt)
    local l = World.w.lightning
    if l.lvl == 0 then return end
    l.t = l.t - dt
    if l.t > 0 then return end
    local cand = {}
    for _, e in ipairs(World.enemies) do
        if not e.dead and dist(e.x, e.y, player.x, player.y) < 520 then cand[#cand + 1] = e end
    end
    if #cand == 0 then return end
    l.t = 2.0 * World.stat.cooldown
    local evo = World.evolved.lightning
    local n = 1 + math.floor(l.lvl / 2) + (evo and 3 or 0)
    for _ = 1, n do
        local e = cand[love.math.random(#cand)]
        strike(e.x, e.y, evo and 72 or 50, 22 + l.lvl * 7)
    end
end

local function updateBoomerang(dt)
    local b = World.w.boomerang
    local evo = World.evolved.boomerang
    if b.lvl > 0 then
        b.t = b.t - dt
        if b.t <= 0 then
            local target = nearestEnemy(560)
            if target then
                b.t = 1.5 * World.stat.cooldown
                local base = math.atan2(target.y - player.y, target.x - player.x)
                local n = 1 + math.floor(b.lvl / 3) + (evo and 1 or 0)
                for i = 1, n do
                    local a = base + (i - (n + 1) / 2) * 0.55
                    World.boomers[#World.boomers + 1] = {
                        x = player.x, y = player.y, vx = math.cos(a) * 430, vy = math.sin(a) * 430,
                        ang = 0, phase = "out", t = 0, hit = {},
                        dmg = (12 + b.lvl * 4) * (evo and 1.5 or 1), r = evo and 24 or 16, scale = evo and 3.6 or 2.4,
                    }
                end
                Audio.play('whoosh', 0.7)
            end
        end
    end
    for i = #World.boomers, 1, -1 do
        local m = World.boomers[i]
        m.ang = m.ang + 14 * dt
        m.t = m.t + dt
        if m.phase == "out" then
            m.x, m.y = m.x + m.vx * dt, m.y + m.vy * dt
            if m.t > 0.55 then m.phase, m.hit = "back", {} end
        else
            local dx, dy = player.x - m.x, player.y - m.y
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            m.x, m.y = m.x + dx / d * 540 * dt, m.y + dy / d * 540 * dt
            if d < 24 then m.dead = true end
        end
        if m.t > 3.5 then m.dead = true end
        if not m.dead then
            for _, e in ipairs(World.enemies) do
                if not e.dead and not m.hit[e] and dist(m.x, m.y, e.x, e.y) < e.r + m.r then
                    m.hit[e] = true
                    damageEnemy(e, m.dmg)
                end
            end
        end
        if m.dead then table.remove(World.boomers, i) end
    end
end

local function updateEnemyShots(dt)
    for i = #World.eshots, 1, -1 do
        local s = World.eshots[i]
        s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
        s.life = s.life - dt
        if dist(s.x, s.y, player.x, player.y) < PLAYER_R + 4 then
            if hurtPlayer(s.dmg) then s.life = 0 end
        end
        if s.life <= 0 then table.remove(World.eshots, i) end
    end
end

---------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------
function gainXp(v)
    World.xp = World.xp + v * World.stat.xpMul
    while World.xp >= World.xpNext do
        World.xp = World.xp - World.xpNext
        World.level = World.level + 1
        World.xpNext = math.floor(World.xpNext * 1.3 + 3)
        World.pending = World.pending + 1
        Audio.play('levelup', 1)
    end
end

local function bankRun()
    if World.banked then return end
    World.banked = true
    local bonus = math.floor(World.time / 30)
    local picked = math.floor(World.coins)
    local win = World.won and World.WIN_BONUS or 0
    World.summary = { picked = picked, bonus = bonus, win = win, total = picked + bonus + win }
    World.newBest = Save.setBest(World.char.id, World.time)
    Save.recordRun(World.kills)
    Save.add(World.summary.total)
end

local function die()
    World.over = true
    Audio.play('gameover', 1)
    Audio.setMusicVolume(0.3)
    Audio.setMusicPitch(0.8)
    bankRun()
end

local function revive()
    World.revives = World.revives - 1
    player.hp = math.floor(player.maxHp * 0.5)
    player.invuln = 2.5
    World.banner = { txt = "SECOND WIND!", t = 2.2 }
    Audio.play('revive', 1)
    novaBlast(320, 60 + World.level * 6)
    for i = #World.eshots, 1, -1 do World.eshots[i] = nil end
end

function World.update(dt)
    if World.over or World.choices or World.paused or World.victory then return end
    dt = math.min(dt, 1 / 20)

    World.time = World.time + dt
    if not World.won and World.time >= World.WIN_TIME then
        World.won, World.victory = true, true
        Save.markWin(World.char.id)
        Audio.play("revive", 1)
        World.banner = nil
        return
    end
    player.update(dt)
    local fx, fy = pushOut(player.x, player.y + 20, 12)
    player.x, player.y = fx, fy - 20
    player.invuln = math.max(0, player.invuln - dt)
    player.hp = math.min(player.maxHp, player.hp + World.stat.regen * dt)
    World.shake = math.max(0, World.shake - dt * 30)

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
    if World.time >= World.nextBoss then
        World.nextBoss = World.nextBoss + 150
        spawnBoss()
    end
    if World.banner then
        World.banner.t = World.banner.t - dt
        if World.banner.t <= 0 then World.banner = nil end
    end

    for _, e in ipairs(World.enemies) do updateEnemy(e, dt) end

    Audio.setMusicPitch(1 + math.min(0.15, World.time / 4000))
    World.chainT = World.chainT - dt
    if World.chainT <= 0 then World.chain = 0 end

    updateBolt(dt)
    updateShots(dt)
    updateOrbit(dt)
    updateNova(dt)
    updateLightning(dt)
    updateBoomerang(dt)
    updateEnemyShots(dt)

    -- contact damage (dodging = i-frames)
    if player.invuln <= 0 and not player.isJumping then
        for _, e in ipairs(World.enemies) do
            if not e.dead and dist(e.x, e.y, player.x, player.y) < e.r + PLAYER_R then
                local dmg = e.def.dmg * dmgScale()
                if e.state == "dash" then dmg = dmg * 1.5 end
                hurtPlayer(dmg)
                break
            end
        end
    end

    -- gems
    for i = #World.gems, 1, -1 do
        local g = World.gems[i]
        local d = dist(g.x, g.y, player.x, player.y)
        if d < World.stat.magnet or g.pull then
            local sp = g.pull and 700 or 420
            g.x = g.x + (player.x - g.x) / d * sp * dt
            g.y = g.y + (player.y - g.y) / d * sp * dt
        end
        if d < 14 then
            gainXp(g.v)
            World.chain = math.min(World.chain + 1, 12)
            World.chainT = 0.35
            Audio.play('pickup', 0.6, 1 + World.chain * 0.06)
            table.remove(World.gems, i)
        end
    end

    -- pickups (coins, hearts, magnets)
    for i = #World.pickups, 1, -1 do
        local p = World.pickups[i]
        p.t = p.t + dt
        local d = dist(p.x, p.y, player.x, player.y)
        if d < World.stat.magnet * 0.8 then
            p.x = p.x + (player.x - p.x) / d * 380 * dt
            p.y = p.y + (player.y - p.y) / d * 380 * dt
        end
        if d < 18 then
            if p.kind == "coin" then
                World.coins = World.coins + p.v * World.stat.coinMul
                Audio.play('coin', 0.7)
            elseif p.kind == "heart" then
                player.hp = math.min(player.maxHp, player.hp + 25)
                addText(player.x, player.y - 30, "+25")
                Audio.play('heal', 0.9)
            else
                for _, g in ipairs(World.gems) do g.pull = true end
                World.banner = World.banner or { txt = "MAGNET!", t = 1.2 }
                Audio.play('heal', 0.9)
            end
            table.remove(World.pickups, i)
        elseif p.t > 40 then
            table.remove(World.pickups, i)
        end
    end

    for i = #World.enemies, 1, -1 do
        if World.enemies[i].dead then table.remove(World.enemies, i) end
    end

    for i = #World.texts, 1, -1 do
        local t = World.texts[i]
        t.t = t.t - dt
        t.y = t.y - 35 * dt
        if t.t <= 0 then table.remove(World.texts, i) end
    end
    for i = #World.parts, 1, -1 do
        local p = World.parts[i]
        p.t = p.t - dt
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        p.vx, p.vy = p.vx * 0.92, p.vy * 0.92
        if p.t <= 0 then table.remove(World.parts, i) end
    end
    for i = #World.rings, 1, -1 do
        World.rings[i].t = World.rings[i].t - dt
        if World.rings[i].t <= 0 then table.remove(World.rings, i) end
    end
    for i = #World.bolts, 1, -1 do
        World.bolts[i].t = World.bolts[i].t - dt
        if World.bolts[i].t <= 0 then table.remove(World.bolts, i) end
    end

    if player.hp <= 0 then
        if World.revives > 0 then revive() else die() end
    end

    if World.pending > 0 and not World.over then
        World.pending = World.pending - 1
        World.choices = rollChoices()
    end
end

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------
local Hud = require('src/Hud')

local function pick(i)
    local u = World.choices and World.choices[i]
    if not u then return end
    u.apply()
    Audio.play('select', 1)
    World.choices = nil
end

function World.grant(id)
    if World.w[id] then
        bump(id)
        return
    end
    for _, u in ipairs(STAT_UPGRADES) do
        if u.id == id then u.apply() end
    end
end

function World.keypressed(key)
    if World.victory then
        if key == "return" or key == "space" then
            World.victory = false
            Audio.play("select", 1)
        elseif key == "escape" and World.onQuit then
            bankRun()
            World.victory = false
            World.onQuit()
        end
    elseif World.choices then
        local n = tonumber(key)
        if n then pick(n) end
    elseif World.over then
        if key == "r" or key == "return" then World.reset()
        elseif key == "escape" and World.onQuit then World.onQuit() end
    elseif World.paused then
        local n = #Hud.PAUSE_ITEMS
        if key == "up" or key == "w" then
            World.pauseSel = ((World.pauseSel or 1) - 2) % n + 1; Audio.play("select", 0.5)
        elseif key == "down" or key == "s" then
            World.pauseSel = (World.pauseSel or 1) % n + 1; Audio.play("select", 0.5)
        elseif key == "return" or key == "space" then World.pauseAction(Hud.PAUSE_ITEMS[World.pauseSel or 1].id)
        elseif key == "escape" or key == "p" then World.pauseAction("resume")
        elseif key == "r" then World.pauseAction("restart")
        elseif key == "h" then World.pauseAction("hero")
        elseif key == "q" then World.pauseAction("quit") end
    elseif key == "escape" or key == "p" then
        World.paused = true
        World.pauseSel = 1
    end
end

function World.pauseAction(id)
    if id == "resume" then
        World.paused = false
        return
    end
    bankRun()
    World.paused = false
    if id == "restart" then
        World.reset()
    elseif id == "hero" then
        if World.onQuit then World.onQuit() end
    elseif id == "quit" then
        love.event.quit()
    end
end

function World.mousepressed(x, y)
    if World.paused then
        local i = Hud.pauseAt(x, y)
        if i then World.pauseSel = i; World.pauseAction(Hud.PAUSE_ITEMS[i].id) end
        return
    end
    if World.victory then World.victory = false; return end
    if World.choices then
        local i = Hud.cardAt(x, y, #World.choices)
        if i then pick(i) end
    elseif World.over then
        World.reset()
    end
end

---------------------------------------------------------------------------
-- Draw
---------------------------------------------------------------------------
local function visibleTiles()
    local x0 = math.floor((World.cam.x - W / 2) / TILE) - 1
    local y0 = math.floor((World.cam.y - H / 2) / TILE) - 1
    return x0, y0, x0 + math.ceil(W / TILE) + 2, y0 + math.ceil(H / TILE) + 2
end

local function drawBackground()
    local x0, y0, x1, y1 = visibleTiles()
    lg.setColor(1, 1, 1)
    for tx = x0, x1 do
        for ty = y0, y1 do
            local v = hash(tx, ty) % 100
            local idx = (v < 55) and 0 or (v < 80) and 1 or (v < 95) and 2 or 3
            lg.draw(A.ground.img, A.ground.quads[idx + 1], tx * TILE, ty * TILE, 0, TILE_SCALE, TILE_SCALE)
        end
    end
end

local function drawDecor()
    local x0, y0, x1, y1 = visibleTiles()
    lg.setColor(1, 1, 1)
    for tx = x0, x1 do
        for ty = y0, y1 do
            local h = hash(tx + 1000, ty - 1000)
            if h % 100 < 14 then
                local k = bit.rshift(h, 8) % #A.decor.quads
                local ox = (bit.rshift(h, 12) % 40) + 12
                local oy = (bit.rshift(h, 18) % 40) + 12
                lg.draw(A.decor.img, A.decor.quads[k + 1], tx * TILE + ox, ty * TILE + oy, 0, 3, 3, 8, 8)
            end
        end
    end
end

local function drawEnemy(e)
    local def = e.def
    local s = A[def.sprite]
    local fi = math.floor(World.time * def.fps + e.wob)
    local sc = def.scale * (e.elite and 1.3 or 1)
    lg.setColor(0, 0, 0, 0.25)
    lg.ellipse("fill", e.x, e.y + e.r * 0.8, e.r * 0.9, e.r * 0.3)
    if e.flash > 0 then lg.setColor(1, 0.7, 0.7)
    elseif e.state == "wind" then
        local k = 0.5 + 0.5 * math.sin(World.time * 40)
        lg.setColor(1, 0.4 + 0.4 * k, 0.4 + 0.4 * k)
    elseif e.boss then lg.setColor(0.78, 0.5, 1)
    elseif e.elite then lg.setColor(1, 0.85, 0.35)
    else lg.setColor(1, 1, 1) end
    local x, y = e.x, e.y
    if e.state == "wind" then x = x + math.sin(World.time * 60) * 1.5 end
    frame(s, e.state == "wind" and 0 or fi, x, y, 0, sc * e.face, sc)
    if e.elite then
        lg.setColor(1, 0.85, 0.35, 0.5 + 0.3 * math.sin(World.time * 6))
        lg.circle("line", e.x, e.y, e.r + 6)
    end
end

local drawList = {}

local function drawWorldObjects(font)
    -- trees + enemies + player, y-sorted by their feet
    local n = 0
    local x0, y0, x1, y1 = visibleTiles()
    for tx = x0, x1 do
        for ty = y0, y1 do
            local t = treeAt(tx, ty)
            if t then n = n + 1; drawList[n] = { y = t.y, tree = t } end
        end
    end
    for _, e in ipairs(World.enemies) do
        n = n + 1
        drawList[n] = { y = e.y + e.r * 0.7, enemy = e }
    end
    n = n + 1
    drawList[n] = { y = player.y + 20, player = true }
    for i = #drawList, n + 1, -1 do drawList[i] = nil end
    table.sort(drawList, function(a, b) return a.y < b.y end)

    for i = 1, n do
        local o = drawList[i]
        if o.enemy then drawEnemy(o.enemy)
        elseif o.tree then
            lg.setColor(0, 0, 0, 0.25)
            lg.ellipse("fill", o.tree.x, o.tree.y, 26, 8)
            lg.setColor(1, 1, 1)
            frame(A.tree, 0, o.tree.x, o.tree.y, 0, 2.5, 2.5, 37)
        else
            lg.setColor(0, 0, 0, 0.3)
            lg.ellipse("fill", player.x, player.y + 31, 19, 6)
            lg.setColor(1, 1, 1, 0.28)
            lg.ellipse("line", player.x, player.y + 31, 23, 8)
            local blink = (player.invuln > 0 and math.floor(World.time * 20) % 2 == 0) and 0.4 or 1
            lg.setColor(1, 1, 1, blink)
            player.draw()
        end
    end
end

local function drawLightning(b)
    local k = b.t / 0.32
    local x, y = b.x, b.y
    -- flash disc
    lg.setColor(1, 0.95, 0.5, 0.35 * k)
    lg.circle("fill", x, y, b.r * (1.2 - 0.4 * k))
    -- jagged bolt from the sky
    local rnd = love.math.newRandomGenerator(b.seed)
    local px, py = x + rnd:random(-30, 30), y - 420
    local segs = 9
    for i = 1, segs do
        local ny = y - 420 + (420 * i / segs)
        local nx = (i == segs) and x or (x + rnd:random(-26, 26))
        lg.setColor(1, 0.95, 0.4, k)
        lg.setLineWidth(6)
        lg.line(px, py, nx, ny)
        lg.setColor(1, 1, 1, k)
        lg.setLineWidth(2)
        lg.line(px, py, nx, ny)
        px, py = nx, ny
    end
    lg.setLineWidth(1)
end

function World.drawBackdrop(t)
    World.cam.x, World.cam.y = t * 25, t * 12
    lg.push()
    lg.translate(math.floor(W / 2 - World.cam.x), math.floor(H / 2 - World.cam.y))
    drawBackground()
    drawDecor()
    lg.pop()
    lg.setColor(1, 1, 1, 0.9)
    lg.draw(A.vignette, 0, 0, 0, W / A.vignette:getWidth(), H / A.vignette:getHeight())
end

function World.draw()
    lg.push()
    local sx = World.shake > 0 and love.math.random(-World.shake, World.shake) or 0
    local sy = World.shake > 0 and love.math.random(-World.shake, World.shake) or 0
    lg.translate(math.floor(W / 2 - World.cam.x + sx), math.floor(H / 2 - World.cam.y + sy))

    drawBackground()
    drawDecor()

    for _, g in ipairs(World.gems) do
        lg.setColor(1, 1, 1)
        local bob = math.sin(World.time * 4 + g.x) * 2
        frame(g.v >= 5 and A.gemBig or A.gem, math.floor(World.time * 6 + g.x), g.x, g.y + bob, 0, 2)
    end
    for _, p in ipairs(World.pickups) do
        lg.setColor(1, 1, 1, p.t > 32 and (math.floor(p.t * 8) % 2 == 0 and 0.4 or 1) or 1)
        local bob = math.sin(World.time * 5 + p.x) * 3
        if p.kind == "coin" then
            frame(A.coin, math.floor(World.time * 8 + p.x), p.x, p.y + bob, 0, 2.2)
        elseif p.kind == "heart" then
            frame(A.heart, 0, p.x, p.y + bob, 0, 2.2)
        else
            frame(A.magnet, 0, p.x, p.y + bob, 0, 2.2)
        end
    end

    drawWorldObjects()

    for _, p in ipairs(orbPositions()) do
        lg.setColor(1, 1, 1)
        frame(A.orb, math.floor(World.time * 10), p.x, p.y, 0, 2.5)
    end
    for _, s in ipairs(World.shots) do
        lg.setColor(1, 1, 1)
        frame(A.bolt, math.floor(World.time * 20), s.x, s.y, s.ang, 2)
    end
    for _, m in ipairs(World.boomers) do
        lg.setColor(0, 0, 0, 0.25)
        lg.ellipse("fill", m.x, m.y + 22, 12, 4)
        lg.setColor(1, 1, 1)
        frame(A.leaf, 0, m.x, m.y, m.ang, m.scale)
    end
    for _, s in ipairs(World.eshots) do
        lg.setColor(1, 1, 1)
        frame(A.arrow, 0, s.x, s.y, s.ang, 2.2)
    end
    for _, b in ipairs(World.bolts) do drawLightning(b) end

    for _, p in ipairs(World.parts) do
        local c = p.color
        lg.setColor(c[1], c[2], c[3], math.min(1, p.t * 3))
        lg.rectangle("fill", p.x, p.y, p.size, p.size)
    end
    for _, r in ipairs(World.rings) do
        local k = 1 - r.t / 0.35
        lg.setColor(1, 0.9, 0.5, 1 - k)
        lg.setLineWidth(4)
        lg.circle("line", r.x, r.y, r.r + (r.max - r.r) * k)
        lg.setLineWidth(1)
    end
    Hud.drawDamageTexts(World.texts)

    lg.pop()

    lg.setColor(1, 1, 1, 0.9)
    lg.draw(A.vignette, 0, 0, 0, W / A.vignette:getWidth(), H / A.vignette:getHeight())
    Hud.draw(World)
end

return World
