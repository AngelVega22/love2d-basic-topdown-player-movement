-- Persistent progress: coins, permanent upgrades, unlocked heroes, best times.
local Save = {}

local FILE = "save.dat"

local function defaults()
    return {
        coins = 0, runs = 0, kills = 0,
        upg = {},
        unlocked = { arcane = true, pyro = true, warden = true },
        best = {}, wins = {},
    }
end

Save.data = defaults()

function Save.load()
    local d = defaults()
    local ok, str = pcall(love.filesystem.read, FILE)
    if ok and str then
        for line in str:gmatch("[^\r\n]+") do
            local k, v = line:match("^([%w%._]+)=(.+)$")
            v = tonumber(v)
            if k and v then
                local a, b = k:match("^(%w+)%.(%w+)$")
                if a == "upg" then d.upg[b] = v
                elseif a == "unlocked" then d.unlocked[b] = v > 0
                elseif a == "best" then d.best[b] = v
                elseif a == "wins" then d.wins[b] = v
                elseif d[k] ~= nil and type(d[k]) == "number" then d[k] = v end
            end
        end
    end
    Save.data = d
end

function Save.save()
    local d = Save.data
    local out = { "coins=" .. math.floor(d.coins), "runs=" .. d.runs, "kills=" .. d.kills }
    for k, v in pairs(d.upg) do out[#out + 1] = "upg." .. k .. "=" .. v end
    for k, v in pairs(d.unlocked) do out[#out + 1] = "unlocked." .. k .. "=" .. (v and 1 or 0) end
    for k, v in pairs(d.best) do out[#out + 1] = "best." .. k .. "=" .. math.floor(v) end
    for k, v in pairs(d.wins) do out[#out + 1] = "wins." .. k .. "=" .. v end
    pcall(love.filesystem.write, FILE, table.concat(out, "\n") .. "\n")
end

function Save.coins() return Save.data.coins end
function Save.add(n) Save.data.coins = Save.data.coins + n; Save.save() end
function Save.level(id) return Save.data.upg[id] or 0 end
function Save.isUnlocked(id) return Save.data.unlocked[id] == true end
function Save.best(id) return Save.data.best[id] or 0 end
function Save.wins(id) return Save.data.wins[id] or 0 end

function Save.markWin(id)
    Save.data.wins[id] = (Save.data.wins[id] or 0) + 1
    Save.save()
end

function Save.setBest(id, t)
    if t > (Save.data.best[id] or 0) then
        Save.data.best[id] = t
        Save.save()
        return true
    end
    return false
end

function Save.recordRun(kills)
    Save.data.runs = Save.data.runs + 1
    Save.data.kills = Save.data.kills + kills
    Save.save()
end

-- Returns true on success. `cost` is deducted only if affordable.
function Save.spend(cost)
    if Save.data.coins < cost then return false end
    Save.data.coins = Save.data.coins - cost
    Save.save()
    return true
end

function Save.buyUpgrade(id, cost, max)
    if Save.level(id) >= max or not Save.spend(cost) then return false end
    Save.data.upg[id] = Save.level(id) + 1
    Save.save()
    return true
end

function Save.unlock(id, cost)
    if Save.isUnlocked(id) or not Save.spend(cost) then return false end
    Save.data.unlocked[id] = true
    Save.save()
    return true
end

return Save
