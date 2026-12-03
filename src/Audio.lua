-- Tiny audio manager: pooled SFX with rate limiting + looping music.
local Audio = {
    sfx = {},
    last = {},
    music = nil,
    sfxVol = 0.6,
    musicVol = 0.35,
    muted = false,
}

local NAMES = { "shoot", "hit", "kill", "pickup", "levelup", "hurt", "dodge", "nova", "gameover", "select", "zap", "whoosh", "coin", "heal", "buy", "deny", "revive" }
local MIN_GAP = { shoot = 0.05, hit = 0.04, kill = 0.03, pickup = 0.025, hurt = 0.2 }
local POOL = 4

function Audio.load()
    local ok = pcall(function()
        for _, n in ipairs(NAMES) do
            local path = "audio/" .. n .. ".wav"
            if love.filesystem.getInfo(path) then
                local src = love.audio.newSource(path, "static")
                local pool = { src }
                for i = 2, POOL do pool[i] = src:clone() end
                Audio.sfx[n] = { pool = pool, i = 0 }
            end
        end
        if love.filesystem.getInfo("audio/music.wav") then
            Audio.music = love.audio.newSource("audio/music.wav", "stream")
            Audio.music:setLooping(true)
            Audio.music:setVolume(Audio.musicVol)
        end
    end)
    if not ok then Audio.sfx = {}; Audio.music = nil end
end

function Audio.play(name, vol, pitch)
    if Audio.muted then return end
    local s = Audio.sfx[name]
    if not s then return end
    local now = love.timer.getTime()
    local gap = MIN_GAP[name]
    if gap and Audio.last[name] and now - Audio.last[name] < gap then return end
    Audio.last[name] = now
    s.i = s.i % #s.pool + 1
    local src = s.pool[s.i]
    src:stop()
    src:setVolume((vol or 1) * Audio.sfxVol)
    src:setPitch((pitch or 1) * (0.95 + love.math.random() * 0.1))
    src:play()
end

function Audio.playMusic()
    if Audio.music and not Audio.muted then
        Audio.music:setPitch(1)
        Audio.music:play()
    end
end

function Audio.setMusicPitch(p)
    if Audio.music then Audio.music:setPitch(p) end
end

function Audio.setMusicVolume(v)
    if Audio.music then Audio.music:setVolume(v * Audio.musicVol) end
end

function Audio.toggleMute()
    Audio.muted = not Audio.muted
    if Audio.muted then
        if Audio.music then Audio.music:pause() end
    else
        if Audio.music then Audio.music:play() end
    end
end

return Audio
