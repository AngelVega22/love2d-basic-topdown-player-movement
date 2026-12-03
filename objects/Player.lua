player = {}

function player.load(sprites, anims)
    player.x = 500
    player.y = 300
    player.baseSpeed = 200
    player.runSpeed = 200
    player.speedMul = 1
    player.jumpCd = 0
    player.hp, player.maxHp, player.invuln = 100, 100, 0

    player.sprites = sprites
    player.animations = anims

    player.direction = 1
    player.facing = "down"
    player.moving = false
    player.running = false
    player.jumping = false

    player.spriteSheet = sprites.idle
    player.animation = anims.down
    player.isJumping = false
    player.jumpTimer = 0
    player.jumpDuration = 0.54 -- frame duration * number of frames

end

function player.update(dt)
    local moveX, moveY = 0, 0
    local newFacing = nil

    local spacePressed = love.keyboard.isDown("space")
    player.running = love.keyboard.isDown("lshift", "rshift")

    local currentSpeed = (player.running and player.runSpeed or player.baseSpeed) * player.speedMul

    -- Movimiento horizontal
    if love.keyboard.isDown("right", "d") then
        moveX = 1
        player.direction = 1
        newFacing = "side"
    elseif love.keyboard.isDown("left", "a") then
        moveX = -1
        player.direction = -1
        newFacing = "side"
    end

    -- Movimiento vertical
    if love.keyboard.isDown("up", "w") then
        moveY = -1
        newFacing = "up"
    elseif love.keyboard.isDown("down", "s") then
        moveY = 1
        newFacing = "down"
    end

    player.moving = moveX ~= 0 or moveY ~= 0

    if player.moving then
        local len = math.sqrt(moveX * moveX + moveY * moveY)
        player.x = player.x + moveX / len * currentSpeed * dt
        player.y = player.y + moveY / len * currentSpeed * dt
        player.facing = newFacing or player.facing
    end

    local key = player.facing

    -- Saltar si se presionó espacio y no está saltando
    player.jumpCd = math.max(0, player.jumpCd - dt)
    if spacePressed and not player.isJumping and player.jumpCd <= 0 then
        player.isJumping = true
        player.jumpTimer = 0
        player.jumpCd = 1.5
        require("src/Audio").play("dodge", 0.9)
    end

    -- Lógica de salto
    if player.isJumping then
        player.jumpTimer = player.jumpTimer + dt

        -- Animación de salto
        player.spriteSheet = player.sprites.jump
        player.animation = player.animations[key .. "Jump"]

        -- Dodge: dash forward while jumping
        local dashX = (player.facing == "side") and player.direction or 0
        local dashY = (player.facing == "down") and 1 or ((player.facing == "up") and -1 or 0)
        player.x = player.x + dashX * 330 * dt
        player.y = player.y + dashY * 330 * dt

        -- Terminar salto al completar duración
        if player.jumpTimer >= player.jumpDuration then
            player.isJumping = false
            player.jumpTimer = 0
        end

    -- Si no está saltando, usar animaciones normales
    elseif player.moving then
        player.spriteSheet = player.running and player.sprites.run or player.sprites.walk
        player.animation = player.running and player.animations[key .. "Running"]
                                        or player.animations[key .. "Walking"]
    else
        player.spriteSheet = player.sprites.idle
        player.animation = player.animations[key]
    end


    player.animation:update(dt)
end


function player.draw()
    local scale = 3
    player.animation:draw(
        player.spriteSheet,
        player.x,
        player.y,
        0,
        scale * player.direction,
        scale,
        40,
        40
    )
end

function player.debugDraw()
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("X: " .. math.floor(player.x), 10, 0)
    love.graphics.print("Y: " .. math.floor(player.y), 10, 30)
    love.graphics.print("Moving: " .. tostring(player.moving), 10, 60)
    love.graphics.print("Jumping: " .. tostring(player.isJumping), 10, 90)
    love.graphics.print("Jump Timer: " .. string.format("%.2f", player.jumpTimer), 10, 120)
    love.graphics.print("Facing: " .. player.facing, 10, 150)
end
