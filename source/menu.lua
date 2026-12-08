
-- Define constants
local pd <const> = playdate
local gfx <const> = pd.graphics
local tmr <const> = pd.timer
local ease <const> = pd.easingFunctions

local screenWidth <const> = 400
local screenHeight <const> = 240
local screenCenterX <const> = screenWidth / 2

local wheelDither <const> = {0xAA, 0x0, 0x80, 0x0, 0x80, 0x0, 0x80, 0x0}

local menuItems <const> = {
    "tutorialSelect",
    "songSelect",
    "settings",
    "stats",
    --"levelEditor",
    "discord"
}
local menuItemNames <const> = {
    "Tutorial",
    "Songs",
    "Settings",
    "Stats",
    --"Level Editor",
    "Discord"
}
local menuIcons <const> = {
    tutorialSelect = gfx.image.new("sprites/tutorialSelect.pdi"),
    songSelect = gfx.image.new("sprites/songSelect.pdi"),
    settings = gfx.image.new("sprites/settings.pdi"),
    stats = gfx.image.new("sprites/stats.pdi"),
    discord = gfx.image.new("sprites/discord.pdi"),
}

-- Define vars
local init = false

local toTitle = false
local leavingMenu = false
local fadeBlack = 1

local wheel = MainMenuSelector(#menuItems)
local iconX, iconY, textX, textY, textFont, textWidth, textHeight
local padding <const> = 3
wheel.itemDrawFunc = function (i, x, y)
    -- draw icon
    iconX, iconY = pointToTwos(x, y)
    menuIcons[menuItems[i]]:drawCentered(iconX, iconY)

    -- draw menu item names
    textX, textY = pointFromCircle(wheel.x, wheel.y, wheel.radius-64, wheel:getItemPos(i))
    if #menuItemNames[i] > 12 then
        textFont = fontFamilies.orbeatsSmall
    else
        textFont = fontFamilies.orbeatsSans
    end
    textWidth, textHeight = gfx.getTextSize(menuItemNames[i], textFont)
    textX -= textWidth*0.5
    textY -= textHeight*0.5
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(textX-padding, textY-padding, textWidth+padding*2, textHeight+padding*2, 2)
    gfx.drawText(menuItemNames[i], textX, textY, textFont)
end
wheel.x = screenCenterX
wheel.y = 450
local wheelYTimer = tmr.new(0, wheel.y, wheel.y)
wheel.radius = 50
local wheelRadiusTimer = tmr.new(0, wheel.radius, wheel.radius)
wheel:setSelection(2)
if not settings.tutorialPlayed then wheel:setSelection(1) end

local sheen = Sheen()
local inputXTimer = tmr.new(0, 0, 0)
local drawInputPrompts = true
local promptTimer = tmr.new(0, 0, 0)
local startHideAnimation = true



local function startAnim()
    wheel.y = 450
    wheelYTimer = replaceTimer(wheelYTimer, 500, wheel.y, screenHeight, ease.outBack)
    wheel.radius = 50
    wheelRadiusTimer = replaceTimer(wheelRadiusTimer, 500, wheel.radius, 150, ease.outBack)
    sheen:start()
    inputXTimer = replaceTimer(inputXTimer, animationTime, -0.1, 1, ease.outBack)
    startHideAnimation = true
end

function updateMainMenu()
    
    -- initialize animations
    if not init then
        startAnim()
        init = true
    end

    -- play bgm if not already
    playMenuMusic()
    
    -- check inputs
    -- check back inputs
    if downPressed or bPressed then
        if leavingMenu then
            leavingMenu = false
            wheelRadiusTimer = replaceTimer(wheelRadiusTimer, animationTime, wheel.radius, 150, ease.outCubic)
            playSound(sfx.mid)
        else
            toTitle = true
            wheelRadiusTimer = replaceTimer(wheelRadiusTimer, animationTime, wheel.radius, 50, ease.outCubic)
            wheelYTimer = replaceTimer(wheelYTimer, 500, wheel.y, 450, ease.outCubic)
            playSound(sfx.low)
        end
    end
    -- check confirm inputs
    if upPressed or aPressed then
        if toTitle then
            toTitle = false
            wheelRadiusTimer = replaceTimer(wheelRadiusTimer, animationTime, wheel.radius, 150, ease.outCubic)
            wheelYTimer = replaceTimer(wheelYTimer, 500, wheel.y, screenHeight, ease.outBack)
            playSound(sfx.mid)
        else
            leavingMenu = true
            wheelRadiusTimer = replaceTimer(wheelRadiusTimer, animationTime, wheel.radius, 300, ease.outCubic)
            playSound(sfx.play)
        end
    end
    
    -- update the rotary selector
    wheel:update()

    -- set up timers for input prompts when recieving inputs
    if leftHeld or rightHeld or upHeld or downHeld or math.abs(crankChange) > 0.5 then
        promptTimer = replaceTimer(promptTimer, 4000, function()
            drawInputPrompts = true
            inputXTimer = replaceTimer(inputXTimer, animationTime, -0.1, 1, ease.outBack)
            startHideAnimation = true
        end)

        if inputXTimer.value == 0 then
            drawInputPrompts = false
        end
        if startHideAnimation then
            inputXTimer = replaceTimer(inputXTimer, animationTime, 1, -0.1, ease.inBack)
            startHideAnimation = false
        end
    end

    if toTitle or leavingMenu then
        if fadeBlack > 0 then
            fadeBlack -= 0.1
        else
            leavingMenu = false
            init = false
            sheen:stop()

            if toTitle then
                toTitle = false
                return "title"
            end
            
            return menuItems[wheel.selectionRounded]
        end
    else
        fadeBlack = 1
    end

    return "menu"
end


function drawMainMenu()

    -- draw background sheen
    sheen:draw()

    -- draw wheel
    wheel.y = wheelYTimer.value
    wheel.radius = wheelRadiusTimer.value
    gfx.setPattern(wheelDither)
    gfx.fillCircleAtPoint(screenCenterX, wheel.y, wheel.radius)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(5)
    gfx.drawCircleAtPoint(screenCenterX, wheel.y, wheel.radius)

    -- draw the rotary selector items
    wheel:draw()

    -- draw the pointer
    local pointerY = wheel.y-(wheel.radius*1.35)
    pointerImage:draw(screenCenterX-7, pointerY) 

    
    -- draw the input prompts
    local inputX = inputXTimer.value

    if drawInputPrompts then
        local padding = 3
        local roundedness = 3
        local inputY = 3
        -- draw the left prompts
        -- draw the back prompt
        local inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.back, fontFamilies.orbeatsSans)
        local inputXScaled = (inputX-1)*(inputTextWidth+padding*2)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRoundRect(inputXScaled, inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawRoundRect(inputXScaled, inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.drawText(inputText.back, inputXScaled+padding, inputY+padding, fontFamilies.orbeatsSans)
        -- draw the left direction prompt
        inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.left, fontFamilies.orbeatsSans)
        inputXScaled = (inputX-1)*(inputTextWidth+padding*2)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRoundRect(inputXScaled, inputTextHeight+padding*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawRoundRect(inputXScaled, inputTextHeight+padding*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.drawText(inputText.left, inputXScaled+padding, inputY+inputTextHeight+padding*3, fontFamilies.orbeatsSans)


        -- draw the right prompts
        -- draw the confirm prompt
        inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.confirm, fontFamilies.orbeatsSans)
        inputXScaled = screenWidth-inputX*(inputTextWidth+padding*2)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRoundRect(inputXScaled, inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawRoundRect(inputXScaled, inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.drawText(inputText.confirm, inputXScaled+padding, inputY+padding, fontFamilies.orbeatsSans)
        -- draw the right direction prompt
        inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.right, fontFamilies.orbeatsSans)
        inputXScaled = screenWidth-inputX*(inputTextWidth+padding*2)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRoundRect(inputXScaled, inputTextHeight+padding*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawRoundRect(inputXScaled, inputTextHeight+padding*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
        gfx.drawText(inputText.right, inputXScaled+padding, inputY+inputTextHeight+padding*3, fontFamilies.orbeatsSans)
    end

    -- draw fade out
    if fadeBlack ~= 1 then
        gfx.setColor(gfx.kColorBlack)
        gfx.setDitherPattern(fadeBlack)
        gfx.fillRect(0, 0, screenWidth, screenHeight)
    end
end