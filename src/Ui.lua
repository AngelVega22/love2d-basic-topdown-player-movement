-- UI toolkit: measured fonts (text is aligned by glyph ink, not font metrics),
-- panels, bars, icons.
local Ui = { fonts = {}, ink = {}, icons = {}, ready = false }

local lg = love.graphics

Ui.C = {
    bg      = { 0.07, 0.08, 0.13 },
    panel   = { 0.09, 0.11, 0.18 },
    border  = { 0.35, 0.45, 0.65 },
    gold    = { 1.00, 0.82, 0.30 },
    text    = { 0.93, 0.95, 1.00 },
    dim     = { 0.62, 0.68, 0.80 },
    hp      = { 0.90, 0.25, 0.30 },
    hp_d    = { 0.55, 0.12, 0.18 },
    xp      = { 0.35, 0.62, 1.00 },
    xp_d    = { 0.15, 0.28, 0.55 },
    green   = { 0.45, 0.88, 0.50 },
    red     = { 1.00, 0.35, 0.35 },
    boss    = { 0.72, 0.35, 0.95 },
}

local ICON_ORDER = { "heart", "coin", "skull", "bolt", "orbit", "nova", "lightning", "boomerang",
                     "power", "haste", "swift", "magnet", "vital", "regen", "xp", "lock", "star", "dodge" }

-- Measure where the capital letters actually sit inside the font box.
local function measure(font)
    local c = lg.newCanvas(160, 160)
    lg.push("all")
    lg.setCanvas(c)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1)
    lg.setFont(font)
    lg.print("HEXAL", 0, 0)
    lg.setCanvas()
    lg.pop()
    local id = c:newImageData()
    local top, bot
    for y = 0, 159 do
        for x = 0, 159 do
            local _, _, _, a = id:getPixel(x, y)
            if a > 0 then top = top or y; bot = y; break end
        end
    end
    top, bot = top or 0, bot or font:getHeight()
    return { top = top, cap = bot - top + 1 }
end

function Ui.init()
    local path = "fonts/Pixeled.ttf"
    Ui.fonts.s  = lg.newFont(path, 12)
    Ui.fonts.m  = lg.newFont(path, 16)
    Ui.fonts.l  = lg.newFont(path, 24)
    Ui.fonts.xl = lg.newFont(path, 44)
    for name, f in pairs(Ui.fonts) do
        -- Pixeled lacks a few symbols (% < > & * @): borrow them from a plain font.
        local fb = lg.newFont(math.max(8, math.floor(f:getHeight() * 0.62)))
        f:setFallbacks(fb)
        f:setFilter("nearest", "nearest")
        Ui.ink[name] = measure(f)
        f:setLineHeight(math.max(0.5, Ui.ink[name].cap * 1.7 / f:getHeight()))
    end

    local img = lg.newImage("sprites/ui/icons.png")
    img:setFilter("nearest", "nearest")
    Ui.iconImg = img
    for i, n in ipairs(ICON_ORDER) do
        Ui.icons[n] = lg.newQuad((i - 1) * 16, 0, 16, 16, img:getDimensions())
    end
    Ui.ready = true
end

function Ui.color(c, a)
    lg.setColor(c[1], c[2], c[3], a or c[4] or 1)
end

-- Draw an icon with its top-left at (x, y).
function Ui.icon(name, x, y, scale, a)
    local q = Ui.icons[name]
    if not q then return end
    lg.setColor(1, 1, 1, a or 1)
    lg.draw(Ui.iconImg, q, x, y, 0, scale or 2, scale or 2)
end

-- Text whose capital-letter top edge sits exactly at y.
function Ui.text(size, str, x, y, w, align, color, shadow)
    local f = Ui.fonts[size]
    local oy = Ui.ink[size].top
    lg.setFont(f)
    align = align or "left"
    if shadow ~= false then
        lg.setColor(0, 0, 0, 0.75)
        if w then lg.printf(str, x + 1, y - oy + 1, w, align) else lg.print(str, x + 1, y - oy + 1) end
    end
    Ui.color(color or Ui.C.text)
    if w then lg.printf(str, x, y - oy, w, align) else lg.print(str, x, y - oy) end
end

-- Number of wrapped lines `str` takes in width w.
function Ui.lines(size, str, w)
    local _, lines = Ui.fonts[size]:getWrap(str, w)
    return #lines
end

function Ui.lineHeight(size)
    local f = Ui.fonts[size]
    return f:getHeight() * f:getLineHeight()
end

function Ui.capHeight(size) return Ui.ink[size].cap end

function Ui.textWidth(size, str) return Ui.fonts[size]:getWidth(str) end

-- Cap-height-centred single line inside a box.
function Ui.textInBox(size, str, x, y, w, h, align, color)
    Ui.text(size, str, x, y + math.floor((h - Ui.ink[size].cap) / 2), w, align or "center", color)
end

function Ui.panel(x, y, w, h, opts)
    opts = opts or {}
    local r = opts.radius or 6
    local fill = opts.fill or Ui.C.panel
    lg.setColor(0, 0, 0, 0.35)
    lg.rectangle("fill", x + 2, y + 3, w, h, r, r)
    Ui.color(fill, opts.alpha or 0.92)
    lg.rectangle("fill", x, y, w, h, r, r)
    lg.setColor(1, 1, 1, 0.06)
    lg.rectangle("fill", x + 2, y + 2, w - 4, math.max(2, h * 0.28), r, r)
    Ui.color(opts.border or Ui.C.border)
    lg.setLineWidth(opts.line or 2)
    lg.rectangle("line", x, y, w, h, r, r)
    lg.setLineWidth(1)
end

-- Horizontal bar with optional label centred inside it.
function Ui.bar(x, y, w, h, frac, fill, back, label, size)
    frac = math.max(0, math.min(1, frac))
    lg.setColor(0, 0, 0, 0.8)
    lg.rectangle("fill", x - 2, y - 2, w + 4, h + 4, 4, 4)
    Ui.color(back or Ui.C.hp_d)
    lg.rectangle("fill", x, y, w, h, 3, 3)
    if frac > 0 then
        Ui.color(fill)
        lg.rectangle("fill", x, y, math.max(4, w * frac), h, 3, 3)
        lg.setColor(1, 1, 1, 0.28)
        lg.rectangle("fill", x + 2, y + 2, math.max(0, w * frac - 4), math.max(1, h * 0.28), 2, 2)
    end
    if label then Ui.textInBox(size or "s", label, x, y, w, h, "center") end
end

-- Small keycap badge.
function Ui.key(str, x, y, size)
    size = size or "s"
    local w = Ui.textWidth(size, str) + 10
    local h = Ui.capHeight(size) + 8
    lg.setColor(0.2, 0.24, 0.34)
    lg.rectangle("fill", x, y, w, h, 3, 3)
    lg.setColor(0.7, 0.78, 0.95)
    lg.rectangle("line", x, y, w, h, 3, 3)
    Ui.textInBox(size, str, x, y, w, h, "center")
    return w, h
end

return Ui
