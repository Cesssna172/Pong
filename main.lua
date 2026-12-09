local Game = require("game")
local game, fonts, sounds
local particles, trail = {}, {}
local clock, flash = 0, 0
local C = {
    bg = {0.035, 0.055, 0.085}, panel = {0.055, 0.085, 0.12},
    line = {0.14, 0.21, 0.27}, white = {0.91, 0.95, 0.98},
    muted = {0.46, 0.58, 0.66}, green = {0.38, 1, 0.74},
    orange = {1, 0.65, 0.39},
}

local function color(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end
local function text(s, font, x, y, w, align, c)
    love.graphics.setFont(font)
    color(c or C.white)
    love.graphics.printf(s, x, y, w, align or "left")
end

local function tone(frequency, duration)
    local rate = 22050
    local data = love.sound.newSoundData(math.floor(rate * duration), rate, 16, 1)
    for i = 0, data:getSampleCount() - 1 do
        local t = i / rate
        local envelope = math.min(t / 0.004, 1) * (1 - t / duration)^2
        data:setSample(i, math.sin(t * frequency * math.pi * 2) * envelope * 0.16)
    end
    return love.audio.newSource(data, "static")
end

function love.load()
    love.math.setRandomSeed(os.time())
    math.randomseed(os.time())
    love.graphics.setDefaultFilter("linear", "linear")
    game = Game.new()
    fonts = {small = love.graphics.newFont(13), label = love.graphics.newFont(16),
        medium = love.graphics.newFont(25), title = love.graphics.newFont(72),
        score = love.graphics.newFont(64), button = love.graphics.newFont(18)}
    sounds = {}
    local ok, result = pcall(function()
        return {hit = tone(580, 0.065), wall = tone(340, 0.04), score = tone(170, 0.22)}
    end)
    if ok then sounds = result end
end

local function burst(event)
    for _ = 1, event.kind == "score" and 30 or 12 do
        local angle = math.random() * math.pi * 2
        local speed = math.random(65, 230)
        particles[#particles + 1] = {x = event.x, y = event.y,
            vx = math.cos(angle) * speed, vy = math.sin(angle) * speed,
            life = 0.45, c = event.kind == "score" and C.orange or C.green}
    end
end

function love.update(dt)
    dt = math.min(dt, 0.1)
    clock, flash = clock + dt, math.max(0, flash - dt * 3)
    local input = 0
    if love.keyboard.isDown("up", "w") then input = input - 1 end
    if love.keyboard.isDown("down", "s") then input = input + 1 end
    game:update(dt, input)
    for _, event in ipairs(game.events) do
        burst(event)
        if sounds[event.kind] then sounds[event.kind]:stop(); sounds[event.kind]:play() end
        if event.kind == "score" then flash = 0.35; trail = {} end
    end
    for i = #particles, 1, -1 do
        local p = particles[i]
        p.life = p.life - dt
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        if p.life <= 0 then table.remove(particles, i) end
    end
    for i = #trail, 1, -1 do
        trail[i].life = trail[i].life - dt
        if trail[i].life <= 0 then table.remove(trail, i) end
    end
    if game.state == "playing" then
        trail[#trail + 1] = {x = game.ball.x, y = game.ball.y, life = 0.13}
    end
end

local function paddle(p, c)
    color(c, 0.06)
    love.graphics.rectangle("fill", p.x - 7, p.y - 50, 26, 100, 10, 10)
    color(c)
    love.graphics.rectangle("fill", p.x, p.y - 43, 12, 86, 5, 5)
    color(C.white, 0.4)
    love.graphics.rectangle("fill", p.x + 3, p.y - 36, 2, 72, 1, 1)
end

local function card(title, subtitle, button, detail)
    color(C.bg, 0.87)
    love.graphics.rectangle("fill", 1, 112, 958, 458)
    color(C.line)
    love.graphics.rectangle("line", 205, 177, 550, 324, 18, 18)
    color(C.panel)
    love.graphics.rectangle("fill", 206, 178, 548, 322, 18, 18)
    text(title, fonts.title, 220, 198, 520, "center", C.white)
    text(subtitle, fonts.label, 235, 294, 490, "center", C.muted)
    color(C.green)
    love.graphics.rectangle("fill", 330, 354, 300, 48, 8, 8)
    text(button, fonts.button, 330, 367, 300, "center", C.bg)
    text(detail, fonts.small, 230, 430, 500, "center", C.muted)
end

function love.draw()
    love.graphics.clear(C.bg)
    local w, h = love.graphics.getDimensions()
    local scale = math.min(w / Game.width, h / Game.height)
    love.graphics.push()
    love.graphics.translate((w - Game.width * scale) / 2, (h - Game.height * scale) / 2)
    love.graphics.scale(scale)

    text("P O N G", fonts.medium, 36, 29, 200, "left", C.white)
    text("FIRST TO 7", fonts.small, 720, 39, 204, "right", C.muted)
    text("YOU", fonts.small, 292, 24, 100, "center", C.green)
    text("COMPUTER", fonts.small, 568, 24, 100, "center", C.orange)
    text(tostring(game.left.score), fonts.score, 292, 37, 100, "center", C.green)
    text(tostring(game.right.score), fonts.score, 568, 37, 100, "center", C.orange)
    text(":", fonts.medium, 455, 57, 50, "center", C.muted)

    color(C.panel)
    love.graphics.rectangle("fill", 24, 112, 912, 458, 10, 10)
    color(C.line)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", 24, 112, 912, 458, 10, 10)
    for y = 127, 550, 25 do
        color(C.line, 0.75)
        love.graphics.rectangle("fill", 479, y, 2, 11)
    end
    color(C.line, 0.45)
    love.graphics.circle("line", 480, 341, 60)
    paddle(game.left, C.green)
    paddle(game.right, C.orange)
    for _, p in ipairs(trail) do
        color(C.green, p.life / 0.13 * 0.2)
        love.graphics.circle("fill", p.x, p.y, 8 * p.life / 0.13)
    end
    for _, p in ipairs(particles) do
        color(p.c, p.life / 0.45)
        love.graphics.rectangle("fill", p.x - 2, p.y - 2, 4, 4)
    end
    color(C.white, 0.05)
    love.graphics.circle("fill", game.ball.x, game.ball.y, 19)
    color(C.white)
    love.graphics.circle("fill", game.ball.x, game.ball.y, 8)

    if game.state == "ready" then
        text("READY?", fonts.medium, 280, 218, 400, "center", C.white)
        text("SPACE TO SERVE", fonts.label, 280, 257, 400, "center", C.green)
    elseif game.state == "menu" then
        card("PONG", "One ball. Two paddles. First to seven.", "ENTER  /  PLAY",
            "Move: W / S or arrow keys    |    You are the green paddle")
    elseif game.state == "paused" then
        card("PAUSED", "Take a breath. The court can wait.", "SPACE  /  RESUME",
            "R to restart    |    ESC to quit")
    elseif game.state == "over" then
        card(game.winner == "left" and "YOU WIN" or "GAME OVER",
            game.winner == "left" and "A well-earned victory." or "Another round? You've got this.",
            "ENTER  /  PLAY AGAIN", "First to 7 points wins")
    end
    text("W / S  or  UP / DOWN", fonts.small, 36, 600, 300, "left", C.muted)
    text("SPACE  pause / serve     R  restart     ESC  quit", fonts.small,
        350, 600, 574, "right", C.muted)
    if flash > 0 then
        color(C.white, flash * 0.12)
        love.graphics.rectangle("fill", 0, 112, 960, 458)
    end
    love.graphics.pop()
end

function love.keypressed(key)
    if key == "escape" then love.event.quit()
    elseif key == "space" or key == "return" or key == "kpenter" then
        game:action()
    elseif key == "r" then
        game:reset(); game.state = "ready"; trail = {}; particles = {}
    end
end

function love.mousepressed(x, y, button)
    if button ~= 1 then return end
    local w, h = love.graphics.getDimensions()
    local scale = math.min(w / Game.width, h / Game.height)
    x = (x - (w - Game.width * scale) / 2) / scale
    y = (y - (h - Game.height * scale) / 2) / scale
    if game.state ~= "ready" and game.state ~= "playing"
        and x >= 330 and x <= 630 and y >= 354 and y <= 402 then game:action() end
end

function love.focus(focused)
    if not focused and game.state == "playing" then game.state = "paused" end
end
