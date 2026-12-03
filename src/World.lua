-- Survivors-like core: enemies, auto weapons, XP, level-up choices, HUD.
local World = {}

local Audio = require('src/Audio')
local lg = love.graphics
local A = {}
local W, H = 1000, 760
local TILE = 64
local PLAYER_R = 18

local TYPES = {
    slime = { sprite = 'slime', scale = 3, fps = 7, hp = 12, speed = 62,  dmg = 8,  r = 14, xp = 1, color = { 0.30, 0.85, 0.40 } },
    bat   = { sprite = 'bat', scale = 3, fps = 14, hp = 6,  speed = 135, dmg = 5,  r = 10, xp = 1, color = { 0.70, 0.45, 0.95 } },
    brute = { sprite = 'brute', scale = 3, fps = 5, hp = 70, speed = 48,  dmg = 18, r = 26, xp = 6, color = { 0.90, 0.30, 0.30 } },
}

World.CHARS = {
    { id = "arcane",  name = "Arcane",  desc = "Balanced mage. Auto-aims bolts.",
      start = "bolt",  startName = "Magic Bolt",    hp = 100, speed = 1.0,  dmg = 1.0,  tint = { 1, 1, 1 } },
    { id = "pyro",    name = "Pyro",    desc = "Glass cannon. Burns what gets close.",
      start = "orbit", startName = "Fire Orbs", hp = 85,  speed = 1.05, dmg = 1.15, tint = { 1, 1, 1 } },
    { id = "warden",  name = "Warden",  desc = "Slow tank. Shockwaves crush crowds.",
      start = "nova",  startName = "Nova",          hp = 150, speed = 0.9,  dmg = 1.0,  tint = { 1, 1, 1 } },
}
World.cam = { x = 0, y = 0 }

local function dist(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

---------------------------------------------------------------------------
-- Upgrades
---------------------------------------------------------------------------
local EVO_NAMES = { bolt = "STORM BOLT", orbit = "INFERNO RING", nova = "DOUBLE NOVA" }

local function bump(id, max)
    local w = World.w[id]
    w.lvl = w.lvl + 1
    if w.lvl >= max and not World.evolved[id] then
        World.evolved[id] = true
        World.banner = { txt = EVO_NAMES[id] .. " EVOLVED!", t = 2.8 }
    end
end

local UPGRADES = {
    { id = "bolt",   max = 8, weapon = true, name = "Magic Bolt",     desc = "+1 bolt, more damage. MAX: evolves",
      level = function() return World.w.bolt.lvl end,
      apply = function() bump('bolt', 8) end },
    { id = "orbit",  max = 6, weapon = true, name = "Orbiting Orbs",  desc = "Orbs circle and burn. MAX: evolves",
      level = function() return World.w.orbit.lvl end,
      apply = function() bump('orbit', 6) end },
    { id = "nova",   max = 6, weapon = true, name = "Nova",           desc = "Shockwave around you. MAX: evolves",
      level = function() return World.w.nova.lvl end,
      apply = function() bump('nova', 6) end },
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

local function frame(s, i, x, y, rot, sx, sy)
    local q = s.quads[i % #s.quads + 1]
    lg.draw(s.img, q, x, y, rot or 0, sx or 1, sy or sx or 1, s.fw / 2, s.fh / 2)
end

function World.loadAssets()
    Audio.load()
    A.slime  = sheet("sprites/enemies/slime.png", 16, 16)
    A.bat    = sheet("sprites/enemies/bat.png", 18, 16)
    A.brute  = sheet("sprites/enemies/brute.png", 26, 26)
    A.gem    = sheet("sprites/fx/gem.png", 10, 10)
    A.gemBig = sheet("sprites/fx/gem_big.png", 14, 14)
    A.bolt   = sheet("sprites/fx/bolt.png", 20, 10)
    A.orb    = sheet("sprites/fx/orb.png", 16, 16)
    A.ground = sheet("sprites/world/ground.png", 32, 32)
    A.decor  = sheet("sprites/world/decor.png", 16, 16)
    A.vignette = lg.newImage("sprites/world/vignette.png")
    A.vignette:setFilter("linear", "linear")
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------
local function loadBest(id)
    local ok, data = pcall(love.filesystem.read, "best_" .. id .. ".txt")
    return (ok and tonumber(data)) or 0
end

local function saveBest(id, t)
    pcall(love.filesystem.write, "best_" .. id .. ".txt", tostring(math.floor(t)))
end

function World.getBest(id) return loadBest(id) end

function World.reset(char)
    World.char = char or World.char or World.CHARS[1]
    local c = World.char
    local set = World.sets and World.sets[c.id]
    if set then
        player.sprites, player.animations = set.sprites, set.anims
        player.spriteSheet, player.animation = set.sprites.idle, set.anims.down
    end
    World.enemies, World.shots, World.gems, World.texts, World.rings = {}, {}, {}, {}, {}
    World.parts = {}
    World.chain, World.chainT = 0, 0
    World.time, World.kills = 0, 0
    World.spawnTimer = 0.5
    World.level, World.xp, World.xpNext, World.pending = 1, 0, 5, 0
    World.choices = nil
    World.over = false
    World.best = loadBest(c.id)
    World.evolved, World.banner, World.boss, World.paused = {}, nil, nil, false
    World.nextBoss = 150
    World.newBest = false
    World.w = {
        bolt  = { lvl = c.start == 'bolt' and 1 or 0, t = 0 },
        orbit = { lvl = c.start == 'orbit' and 1 or 0, angle = 0 },
        nova  = { lvl = c.start == 'nova' and 1 or 0, t = 0 },
    }
    World.stat = { damage = c.dmg, magnet = 90, cooldown = 1, speed = c.speed, regen = 0 }
    World.cam = { x = 0, y = 0 }
    World.shake = 0

    player.x, player.y = 0, 0
    player.maxHp, player.hp = c.hp, c.hp
    player.invuln = 0
    player.speedMul = c.speed
    player.jumpCd = 0

    Audio.setMusicVolume(1)
    Audio.playMusic()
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
        wob = love.math.random() * 6, face = 1,
    }
end

local BOSS = { sprite = 'brute', scale = 6, fps = 4, hp = 350, speed = 52, dmg = 28, r = 52, xp = 6,
               color = { 0.7, 0.3, 0.9 } }

local function spawnBoss()
    local a = love.math.random() * math.pi * 2
    local hp = BOSS.hp * (1 + World.time / 100)
    local e = {
        kind = "brute", def = BOSS, boss = true, hp = hp, maxHp = hp, r = BOSS.r,
        x = player.x + math.cos(a) * 560, y = player.y + math.sin(a) * 560,
        flash = 0, orbitCd = 0, wob = 0, face = 1,
    }
    World.enemies[#World.enemies + 1] = e
    World.boss = e
    World.banner = { txt = "A BOSS APPEARS!", t = 2.8 }
    Audio.play('nova', 1)
    World.shake = 10
end

local function addText(x, y, txt, color)
    if #World.texts > 80 then return end
    World.texts[#World.texts + 1] = { x = x, y = y, txt = txt, t = 0.6, color = color }
end

local gainXp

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

local function damageEnemy(e, dmg)
    dmg = dmg * World.stat.damage
    e.hp = e.hp - dmg
    e.flash = 0.1
    addText(e.x, e.y - e.r, tostring(math.floor(dmg)))
    burst(e.x, e.y, { 1, 1, 1 }, 2, 90)
    Audio.play('hit', 0.7)
    if e.hp <= 0 and not e.dead then
        e.dead = true
        burst(e.x, e.y, e.def.color, 9, 170)
        Audio.play('kill', 0.9)
        World.kills = World.kills + 1
        if e.boss then
            for i = 1, 6 do
                local a = i * math.pi / 3
                World.gems[#World.gems + 1] = { x = e.x + math.cos(a) * 40, y = e.y + math.sin(a) * 40, v = 6 }
            end
            player.hp = math.min(player.maxHp, player.hp + 30)
            World.banner = { txt = "BOSS DEFEATED!", t = 2.5 }
            World.boss = nil
            burst(e.x, e.y, e.def.color, 40, 320)
            World.shake = 12
        elseif #World.gems >= 300 then
            gainXp(e.def.xp)
        else
            World.gems[#World.gems + 1] = { x = e.x, y = e.y, v = e.def.xp }
        end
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
    if b.lvl == 0 then return end
    b.t = b.t - dt
    if b.t > 0 then return end
    local target = nearestEnemy(520)
    if not target then return end
    b.t = 0.85 * World.stat.cooldown
    Audio.play('shoot', 0.8)

    local base = math.atan2(target.y - player.y, target.x - player.x)
    local n = b.lvl + (World.evolved.bolt and 2 or 0)
    local spread = 0.18
    for i = 1, n do
        local a = base + (i - (n + 1) / 2) * spread
        World.shots[#World.shots + 1] = {
            x = player.x, y = player.y,
            vx = math.cos(a) * 520, vy = math.sin(a) * 520,
            ang = a, dmg = (8 + b.lvl * 2) * (World.evolved.bolt and 1.5 or 1),
            pierce = World.evolved.bolt and 99 or (1 + math.floor(b.lvl / 3)),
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
    local n = o.lvl + 2 + (World.evolved.orbit and 2 or 0)
    local radius = 85 + o.lvl * 4 + (World.evolved.orbit and 25 or 0)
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

local function novaBlast()
    local n = World.w.nova
    local radius = 110 + n.lvl * 18
    local dmg = 14 + n.lvl * 5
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
end

local function updateNova(dt)
    local n = World.w.nova
    if n.lvl == 0 then return end
    if n.second then
        n.second = n.second - dt
        if n.second <= 0 then n.second = nil; novaBlast() end
    end
    n.t = n.t - dt
    if n.t > 0 then return end
    n.t = 3.2 * World.stat.cooldown
    novaBlast()
    if World.evolved.nova then n.second = 0.35 end
end

---------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------
function gainXp(v)
    World.xp = World.xp + v
    while World.xp >= World.xpNext do
        World.xp = World.xp - World.xpNext
        World.level = World.level + 1
        World.xpNext = math.floor(World.xpNext * 1.3 + 3)
        World.pending = World.pending + 1
        Audio.play('levelup', 1)
    end
end

local function die()
    World.over = true
    Audio.play('gameover', 1)
    Audio.setMusicVolume(0.3)
    Audio.setMusicPitch(0.8)
    if World.time > World.best then
        World.best = World.time
        World.newBest = true
        saveBest(World.char.id, World.time)
    end
end

function World.update(dt)
    if World.over or World.choices or World.paused then return end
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

    if World.time >= World.nextBoss then
        World.nextBoss = World.nextBoss + 150
        spawnBoss()
    end
    if World.banner then
        World.banner.t = World.banner.t - dt
        if World.banner.t <= 0 then World.banner = nil end
    end

    -- enemies
    for _, e in ipairs(World.enemies) do
        e.flash = math.max(0, e.flash - dt)
        e.orbitCd = math.max(0, e.orbitCd - dt)
        local dx, dy = player.x - e.x, player.y - e.y
        local d = math.max(1, math.sqrt(dx * dx + dy * dy))
        if math.abs(dx) > 2 then e.face = dx > 0 and 1 or -1 end
        e.x = e.x + dx / d * e.def.speed * dt
        e.y = e.y + dy / d * e.def.speed * dt
    end

    -- music gets a little faster the longer you survive
    Audio.setMusicPitch(1 + math.min(0.15, World.time / 4000))
    World.chainT = World.chainT - dt
    if World.chainT <= 0 then World.chain = 0 end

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
                Audio.play('hurt', 1)
                burst(player.x, player.y, { 1, 0.3, 0.3 }, 10, 200)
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
            World.chain = math.min(World.chain + 1, 12)
            World.chainT = 0.35
            Audio.play('pickup', 0.6, 1 + World.chain * 0.06)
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
    for i = #World.parts, 1, -1 do
        local p = World.parts[i]
        p.t = p.t - dt
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        p.vx, p.vy = p.vx * 0.92, p.vy * 0.92
        if p.t <= 0 then table.remove(World.parts, i) end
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
    Audio.play('select', 1)
    World.choices = nil
end

function World.grant(id)
    for _, u in ipairs(UPGRADES) do
        if u.id == id then u.apply() end
    end
end

function World.keypressed(key)
    if World.choices then
        local n = tonumber(key)
        if n then pick(n) end
    elseif World.over then
        if key == "r" then World.reset() elseif key == "escape" and World.onQuit then World.onQuit() end
    elseif key == "escape" or key == "p" then
        World.paused = not World.paused
    elseif World.paused and key == "q" and World.onQuit then
        World.paused = false
        World.onQuit()
    end
end

function World.mousepressed(x, y)
    if World.paused then return end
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
local bit = require('bit')

local function hash(x, y)
    local h = bit.band(bit.bxor(x * 73856093, y * 19349663), 0x7fffffff)
    h = (h * 48271) % 2147483647
    h = bit.bxor(h, bit.rshift(h, 16))
    return bit.band(h, 0x7fffffff)
end

local TILE_SCALE = TILE / 32

local function drawBackground()
    local x0 = math.floor((World.cam.x - W / 2) / TILE) - 1
    local y0 = math.floor((World.cam.y - H / 2) / TILE) - 1
    local nx, ny = math.ceil(W / TILE) + 2, math.ceil(H / TILE) + 2
    lg.setColor(1, 1, 1)
    for tx = x0, x0 + nx do
        for ty = y0, y0 + ny do
            local h = hash(tx, ty)
            local v = h % 100
            local idx = (v < 55) and 0 or (v < 80) and 1 or (v < 95) and 2 or 3
            lg.draw(A.ground.img, A.ground.quads[idx + 1], tx * TILE, ty * TILE, 0, TILE_SCALE, TILE_SCALE)
        end
    end
end

local function drawDecor()
    local x0 = math.floor((World.cam.x - W / 2) / TILE) - 1
    local y0 = math.floor((World.cam.y - H / 2) / TILE) - 1
    local nx, ny = math.ceil(W / TILE) + 2, math.ceil(H / TILE) + 2
    lg.setColor(1, 1, 1)
    for tx = x0, x0 + nx do
        for ty = y0, y0 + ny do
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
    if e.flash > 0 then lg.setColor(2, 2, 2) else lg.setColor(1, 1, 1) end
    lg.setColor(1, 1, 1)
    -- shadow
    lg.setColor(0, 0, 0, 0.25)
    lg.ellipse("fill", e.x, e.y + e.r * 0.8, e.r * 0.9, e.r * 0.3)
    if e.flash > 0 then lg.setColor(1, 0.7, 0.7)
    elseif e.boss then lg.setColor(0.78, 0.5, 1)
    else lg.setColor(1, 1, 1) end
    frame(s, fi, e.x, e.y, 0, def.scale * e.face, def.scale)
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

local function drawChoices(font, big)
    lg.setColor(0, 0, 0, 0.7)
    lg.rectangle("fill", 0, 0, W, H)
    lg.setFont(font)
    lg.setColor(1, 0.9, 0.3)
    lg.setFont(big)
    lg.printf("LEVEL UP!", 0, 170, W, "center")
    lg.setFont(font)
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

local function drawGameOver(font, big)
    lg.setColor(0, 0, 0, 0.75)
    lg.rectangle("fill", 0, 0, W, H)
    lg.setFont(font)
    lg.setColor(1, 0.3, 0.3)
    lg.setFont(big)
    lg.printf("YOU DIED", 0, 230, W, "center")
    lg.setFont(font)
    lg.setColor(1, 1, 1)
    lg.printf("Survived " .. fmtTime(World.time) .. "   Kills " .. World.kills .. "   Level " .. World.level, 0, 320, W, "center")
    lg.printf((World.newBest and "NEW BEST! " or "Best ") .. fmtTime(World.best), 0, 360, W, "center")
    lg.printf("R or click: retry     ESC: menu", 0, 440, W, "center")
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

local function drawOverlays(font, big)
    local b = World.boss
    if b and not b.dead then
        lg.setFont(font)
        bar(250, 66, 500, 14, b.hp / b.maxHp, 0.7, 0.3, 0.9)
        lg.setColor(1, 1, 1)
        lg.printf("BOSS", 250, 82, 500, "center")
    end
    if World.banner then
        lg.setFont(big)
        local a = math.min(1, World.banner.t * 2)
        lg.setColor(0, 0, 0, a * 0.8)
        lg.printf(World.banner.txt, 3, 143, W, "center")
        lg.setColor(1, 0.85, 0.3, a)
        lg.printf(World.banner.txt, 0, 140, W, "center")
        lg.setFont(font)
    end
    if World.paused then
        lg.setColor(0, 0, 0, 0.6)
        lg.rectangle("fill", 0, 0, W, H)
        lg.setColor(1, 1, 1)
        lg.setFont(big)
        lg.printf("PAUSED", 0, 280, W, "center")
        lg.setFont(font)
        lg.printf("ESC resume     Q menu", 0, 360, W, "center")
    end
end

function World.draw(font, big)
    big = big or font
    lg.push()
    local sx = World.shake > 0 and love.math.random(-World.shake, World.shake) or 0
    local sy = World.shake > 0 and love.math.random(-World.shake, World.shake) or 0
    lg.translate(math.floor(W / 2 - World.cam.x + sx), math.floor(H / 2 - World.cam.y + sy))

    drawBackground()
    drawDecor()

    for _, g in ipairs(World.gems) do
        lg.setColor(1, 1, 1)
        local big = g.v >= 5
        local bob = math.sin(World.time * 4 + g.x) * 2
        frame(big and A.gemBig or A.gem, math.floor(World.time * 6 + g.x), g.x, g.y + bob, 0, 2)
    end

    -- y-sorted: enemies behind the player first, then the player, then the rest
    for _, e in ipairs(World.enemies) do
        if e.y <= player.y then drawEnemy(e) end
    end

    lg.setColor(0, 0, 0, 0.3)
    lg.ellipse("fill", player.x, player.y + 31, 19, 6)
    local blink = (player.invuln > 0 and math.floor(World.time * 20) % 2 == 0) and 0.4 or 1
    local tc = World.char.tint
    lg.setColor(tc[1], tc[2], tc[3], blink)
    player.draw()

    for _, e in ipairs(World.enemies) do
        if e.y > player.y then drawEnemy(e) end
    end

    for _, p in ipairs(orbPositions()) do
        lg.setColor(1, 1, 1)
        frame(A.orb, math.floor(World.time * 10), p.x, p.y, 0, 2.5)
    end

    for _, s in ipairs(World.shots) do
        lg.setColor(1, 1, 1)
        frame(A.bolt, math.floor(World.time * 20), s.x, s.y, s.ang, 2)
    end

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

    lg.setFont(font)
    for _, t in ipairs(World.texts) do
        lg.setColor(1, 1, 0.6, math.min(1, t.t * 3))
        lg.print(t.txt, t.x - 8, t.y)
    end

    lg.pop()

    lg.setColor(1, 1, 1, 0.9)
    lg.draw(A.vignette, 0, 0, 0, W / A.vignette:getWidth(), H / A.vignette:getHeight())
    lg.setColor(1, 1, 1)
    drawHud(font)
    drawOverlays(font, big)
    if World.choices then drawChoices(font, big) end
    if World.over then drawGameOver(font, big) end
end

return World
