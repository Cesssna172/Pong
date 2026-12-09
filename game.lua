local Game = {}
Game.__index = Game

Game.width, Game.height = 960, 640
Game.top, Game.bottom = 112, 570
Game.paddleHeight, Game.paddleWidth = 86, 12
Game.radius, Game.targetScore = 8, 7

local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end

function Game.new()
    local self = setmetatable({}, Game)
    self:reset()
    return self
end

function Game:reset()
    self.left = { x = 46, y = 341, score = 0 }
    self.right = { x = 902, y = 341, score = 0 }
    self.events = {}
    self.state = "menu"
    self:resetBall(1)
end

function Game:resetBall(direction)
    self.ball = { x = 480, y = 341, vx = 0, vy = 0, speed = 390 }
    self.direction = direction
    self.aiTimer, self.aiTarget = 0, 341
end

function Game:serve()
    if self.state ~= "ready" then return end
    local angle = (math.random() * 0.7 - 0.35)
    self.ball.vx = math.cos(angle) * self.ball.speed * self.direction
    self.ball.vy = math.sin(angle) * self.ball.speed
    self.state = "playing"
end

function Game:action()
    if self.state == "menu" or self.state == "over" then
        self:reset()
        self.state = "ready"
    elseif self.state == "ready" then
        self:serve()
    elseif self.state == "playing" then
        self.state = "paused"
    elseif self.state == "paused" then
        self.state = "playing"
    end
end

function Game:emit(kind, x, y)
    self.events[#self.events + 1] = { kind = kind, x = x, y = y }
end

function Game:score(side)
    self[side].score = self[side].score + 1
    self:emit("score", self.ball.x, self.ball.y)
    if self[side].score >= self.targetScore then
        self.winner = side
        self.state = "over"
    else
        self.state = "ready"
    end
    self:resetBall(side == "left" and 1 or -1)
end

function Game:hit(paddle, direction)
    local b = self.ball
    local offset = clamp((b.y - paddle.y) / (self.paddleHeight / 2), -1, 1)
    local angle = offset * math.pi * 0.34
    b.speed = math.min(b.speed + 32, 880)
    b.vx = math.cos(angle) * b.speed * direction
    b.vy = math.sin(angle) * b.speed
    b.x = direction == 1 and paddle.x + self.paddleWidth + self.radius
        or paddle.x - self.radius
    self:emit("hit", b.x, b.y)
end

function Game:step(dt, input)
    local half = self.paddleHeight / 2
    self.left.y = clamp(self.left.y + input * 520 * dt, self.top + half, self.bottom - half)
    local b = self.ball
    self.aiTimer = self.aiTimer - dt
    if self.aiTimer <= 0 then
        self.aiTimer = 0.14
        self.aiTarget = b.vx > 0 and b.y + (math.random() - 0.5) * 42 or 341
    end
    local diff = self.aiTarget - self.right.y
    self.right.y = clamp(self.right.y + clamp(diff, -320 * dt, 320 * dt),
        self.top + half, self.bottom - half)
    if self.state ~= "playing" then return end

    b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
    if b.y - self.radius < self.top and b.vy < 0 then
        b.y, b.vy = self.top + self.radius, -b.vy
        self:emit("wall", b.x, b.y)
    elseif b.y + self.radius > self.bottom and b.vy > 0 then
        b.y, b.vy = self.bottom - self.radius, -b.vy
        self:emit("wall", b.x, b.y)
    end
    if b.vx < 0 and b.x - self.radius <= self.left.x + self.paddleWidth
        and b.x >= self.left.x
        and math.abs(b.y - self.left.y) <= half + self.radius then
        self:hit(self.left, 1)
    elseif b.vx > 0 and b.x + self.radius >= self.right.x
        and b.x <= self.right.x + self.paddleWidth
        and math.abs(b.y - self.right.y) <= half + self.radius then
        self:hit(self.right, -1)
    end
    if b.x < -self.radius then self:score("right")
    elseif b.x > self.width + self.radius then self:score("left") end
end

function Game:update(dt, input)
    self.events = {}
    if self.state ~= "playing" and self.state ~= "ready" then return end
    -- Small physics steps keep a fast ball from passing through a paddle.
    dt = math.min(dt, 0.1)
    while dt > 0 do
        local step = math.min(dt, 1 / 240)
        self:step(step, input)
        dt = dt - step
        if self.state == "over" then break end
    end
end

return Game
