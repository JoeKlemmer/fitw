import "CoreLibs/graphics"

local gfx <const> = playdate.graphics
playdate.display.setRefreshRate(10)
local pixievalFont = gfx.font.new("whiteglove-stroked-table-12-15")

local displayHeight = playdate.display.getHeight()
local displayWidth = playdate.display.getWidth()

local explosionImages = {}
for i = 1, 8 do
    explosionImages[i] = gfx.image.new('images/'..i)
end

local ship = {
    x = 5,
    y = 5,
    width = 25,
    height = 15,
    acceleration = 0.5,
    speed = 5,
}
local sub = {
    x = 200,
    y = 220,
    width = 15,
    height = 25,
    speed = 12,
}
local torpedo = {
    y = sub.y + 25,
    x = sub.x + (sub.width / 2) - 2,
    radius = 3,
    acceleration = 0.5,
    speed = 15,
    isFired = false,
    count = 10,
}

local DEBUG = false
--local DEBUG = true

local score = 0
local highScore = nil

local synth = playdate.sound.synth.new(playdate.sound.kWaveSine)

-- Create system menu to clear high score
local menu = playdate.getSystemMenu()
menu:addMenuItem("Clear High Score", function()
	playdate.datastore.write({ highScore = 0 })
end)
menu:addMenuItem("Reset Game", function()
    resetGame()
end)

if DEBUG then
    torpedo.count = 1
end

-- Main game update loop
function playdate.update()
    local time = playdate.getTime()
    if time.second / 5 then
        ship.speed = math.random(2, 20)
    end

    if playdate.buttonJustPressed(playdate.kButtonB) then
        resetGame()
    end

    -- Fire torpedo
    function playdate.AButtonUp()
        playSFX("E4")
        torpedo.isFired = true
        torpedo.x = sub.x + (sub.width / 2) - 2
        torpedo.count -= 1
    end

    if torpedo.isFired then
        moveTorpedo()
    end

    moveSub()
    moveShip()

    -- Check for game over and display final score
    if torpedo.count <= 0 and torpedo.y >= displayHeight then
        checkHighScore(score)
        gfx.clear()
        gfx.drawText("*Game Over!*", displayWidth / 2 - 70, displayHeight / 2 - 50)
        gfx.drawText("Final Score: *" .. score .. "*", displayWidth / 2 - 70, displayHeight /2)
        gfx.drawText("High Score: *" .. highScore .. "*", displayWidth / 2 - 70, displayHeight - 90)
        gfx.drawText("Press *B* to Play Again", displayWidth / 2 - 70, displayHeight - 50)
        return
    end

    draw()
end

-- Draw all game elements on the screen
function draw()
    gfx.clear()
    -- Set sprite update?
    gfx.sprite.update()
    -- Set the font
    gfx.setFont(pixievalFont)
     --Draw a ship
    gfx.fillRect(ship.x, ship.y, ship.width, ship.height)
     --Draw a sub
    gfx.fillRect(sub.x, sub.y, sub.width, sub.height)
    -- Draw a torpedo
     gfx.fillCircleAtPoint(torpedo.x, torpedo.y, torpedo.radius)
    -- Draw score
    gfx.drawText("Score: " .. score, 5, displayHeight - 20)
    gfx.drawText("Torpedoes: " .. torpedo.count, displayWidth - 110, displayHeight - 20)

end

-- Move the submarine left and right
function moveSub()
    if playdate.buttonIsPressed(playdate.kButtonLeft) then
        sub.x -= sub.speed
    end
    if playdate.buttonIsPressed(playdate.kButtonRight) then
        sub.x += sub.speed
    end
    if sub.x < 0 then
        sub.x = 0
    end
    if sub.x + sub.width > displayWidth then
        sub.x = displayWidth - sub.width
    end
end

-- Move the ship and bounce off walls
function moveShip()
    local radians = math.rad(ship.acceleration)
    ship.x = ship.x + math.cos(radians) * ship.speed
    ship.y = ship.y + math.sin(radians) * ship.speed * 20

    -- This keeps the ship in the upper part of the screen
    if ship.x + ship.width >= displayWidth then
        ship.x = displayWidth - ship.width
        ship.acceleration = 180 - ship.acceleration
    end
    if ship.x <= 0 then
        ship.x = 0
        ship.acceleration = 180 - ship.acceleration
    end
    if ship.y + ship.height >= displayHeight - 150 then
        ship.y = displayHeight - 150 - ship.height
        ship.acceleration = -ship.acceleration
    end
    if ship.y <= 0 then
        ship.y = 0
        ship.acceleration = -ship.acceleration
    end

end

-- Move the torpedo and see if it hit the ship
function moveTorpedo()
    torpedo.y = torpedo.y - torpedo.speed

    if torpedoHitsShip(torpedo, ship) then
        playSFX("C4")
        createExplosion(ship.x + ship.width / 2, ship.y + ship.height / 2)
        ship.x = 1
        ship.y = math.random(1, displayHeight - 150 - ship.height)
        torpedo.isFired = false
        torpedo.y = sub.y + 25
        score += 1
        torpedo.count += 1
    end

    if torpedo.y < 0 then
        torpedo.y = sub.y + 25
        torpedo.isFired = false
    end
end

-- Play sound effect
function playSFX(frequency)
    synth:playNote(frequency, 0.1, 0.25)
end

-- Check for collision between torpedo and ship
function torpedoHitsShip(torpedo, ship)
    if torpedo.x + torpedo.radius > ship.x and
       torpedo.x - torpedo.radius < ship.x + ship.width and
       torpedo.y + torpedo.radius > ship.y and
       torpedo.y - torpedo.radius < ship.y + ship.height then
        return true
    else
        return false
    end
end

-- Display explosion animation
function createExplosion(x, y)
    local s = gfx.sprite.new()
    s.frame = 1
    local img = gfx.image.new('images/'..s.frame)
    s:setImage(img)
    s:moveTo(x, y)

    function s:update()
        s.frame += 1
        if s.frame > 11 then
            s:remove()
        else
            local img = gfx.image.new('images/'..s.frame)
            s:setImage(img)
        end
    end

    s:setZIndex(2000)
    s:add()
end

-- Check and update high score
function checkHighScore(currentScore)
    local savedHighScore = playdate.datastore.read()
    if savedHighScore ~= nil and savedHighScore.highScore ~= nil then
        if currentScore > savedHighScore.highScore then
            playdate.datastore.write({ highScore })
            highScore = currentScore
        else
            highScore = savedHighScore.highScore
        end
        highScore = savedHighScore.highScore
    else
        highScore = currentScore
        playdate.datastore.write({ highScore = currentScore })
    end
end

-- Reset game state to start a new game
function resetGame()
    score = 0
    torpedo.count = 5
    torpedo.isFired = false
    torpedo.y = sub.y + 25
end
