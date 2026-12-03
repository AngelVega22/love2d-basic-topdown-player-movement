-- Static game data: heroes, weapons, meta-shop.
local Defs = {}

Defs.TITLE = "HORDEBOUND"

Defs.CHARS = {
    { id = "arcane", name = "Arcane", desc = "Balanced mage. Auto-aims bolts.",
      start = "bolt", hp = 100, speed = 1.0, dmg = 1.0, cost = 0 },
    { id = "pyro", name = "Pyro", desc = "Glass cannon. Burns what gets close.",
      start = "orbit", hp = 85, speed = 1.05, dmg = 1.15, cost = 0 },
    { id = "warden", name = "Warden", desc = "Slow tank. Shockwaves crush crowds.",
      start = "nova", hp = 150, speed = 0.9, dmg = 1.0, cost = 0 },
    { id = "druid", name = "Druid", desc = "Thrown leaf blades that return to you.",
      start = "boomerang", hp = 110, speed = 1.0, dmg = 1.0, cost = 400 },
    { id = "storm", name = "Storm", desc = "Fast and fragile. Calls down lightning.",
      start = "lightning", hp = 80, speed = 1.12, dmg = 1.1, cost = 900 },
}

Defs.WEAPONS = {
    bolt      = { name = "Magic Bolt",    icon = "bolt",      max = 8, evo = "STORM BOLT",
                  desc = "More bolts, more damage. MAX: pierces all" },
    orbit     = { name = "Fire Orbs",     icon = "orbit",     max = 6, evo = "INFERNO RING",
                  desc = "Orbs circle and burn. MAX: bigger ring" },
    nova      = { name = "Nova",          icon = "nova",      max = 6, evo = "DOUBLE NOVA",
                  desc = "Shockwave around you. MAX: strikes twice" },
    lightning = { name = "Lightning",     icon = "lightning", max = 6, evo = "THUNDER GOD",
                  desc = "Strikes random foes. MAX: +3 strikes" },
    boomerang = { name = "Razor Leaf",    icon = "boomerang", max = 6, evo = "LEAF STORM",
                  desc = "Leaf flies out and back. MAX: huge" },
}
Defs.WEAPON_ORDER = { "bolt", "orbit", "nova", "lightning", "boomerang" }
Defs.MAX_WEAPONS = 4

-- Permanent upgrades bought with coins between runs.
Defs.SHOP = {
    { id = "vitality",  name = "Vitality",  icon = "vital",  max = 5, base = 60,  grow = 1.55, desc = "+10% max HP" },
    { id = "might",     name = "Might",     icon = "power",  max = 5, base = 90,  grow = 1.6,  desc = "+6% damage" },
    { id = "swiftness", name = "Swiftness", icon = "swift",  max = 5, base = 70,  grow = 1.5,  desc = "+4% move speed" },
    { id = "magnetism", name = "Magnetism", icon = "magnet", max = 5, base = 50,  grow = 1.45, desc = "+15% pickup range" },
    { id = "wisdom",    name = "Wisdom",    icon = "xp",     max = 5, base = 80,  grow = 1.55, desc = "+8% XP gained" },
    { id = "greed",     name = "Greed",     icon = "coin",   max = 5, base = 70,  grow = 1.55, desc = "+10% coins found" },
    { id = "revive",    name = "Second Wind", icon = "heart", max = 2, base = 350, grow = 2.2, desc = "Revive once per level" },
}

function Defs.shopCost(item, level)
    return math.floor(item.base * item.grow ^ level / 5 + 0.5) * 5
end

function Defs.charById(id)
    for _, c in ipairs(Defs.CHARS) do
        if c.id == id then return c end
    end
end

return Defs
