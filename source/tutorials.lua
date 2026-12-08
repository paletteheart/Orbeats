

-- Define constants
local pd <const> = playdate
local gfx <const> = pd.graphics
local tmr <const> = pd.timer
local ease <const> = pd.easingFunctions
local sin <const> = math.sin

local screenWidth <const> = 400
local screenHeight <const> = 240

local ringDither <const> = {0xFF, 0xDD, 0xFF, 0x77, 0xFF, 0xDD, 0xFF, 0x77}
local planetDither <const> = {0x0, 0x3C, 0x5A, 0x7E, 0x5A, 0x66, 0x3C, 0x0}

local menuItems <const> = {
    "basics",
    "basics2",
    "basics3",
    "basics4",
    "basics5",
    "advanced",
    "advanced2",
}
local menuItemNames <const> = {
    "Basic Controls & Notes",
    "Flipping & Flip Notes",
    "Slide Notes",
    "Hold & Release Notes",
    "Combos and Health",
    "Advanced Note Patterns",
    "Advanced Note Patterns 2",
}
local comboTutorialName <const> = "Combos and Health" -- used to determine which tutorial has the combo text and health bar enabled

local tutorialIcon <const> = gfx.image.new("sprites/tutorialSelect.pdi")
local iconWidth <const>, iconHeight <const> = tutorialIcon:getSize()
local iconCenterX <const>, iconCenterY <const> = iconWidth*0.5, iconHeight*0.5
local iconAngle <const> = -42

local menuTextString <const> = "Read the explanations,\nthen attempt.\nRetry as many times\nas you need."
local function cacheMenuText()
    local textW, textH = gfx.getTextSize(menuTextString, fontFamilies.orbeatsSans)
    local padding = 2
    local imageW, imageH = textW+padding*2, textH+padding*2
    local img = gfx.image.new(imageW, imageH)

    gfx.pushContext(img)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRoundRect(0, 0, imageW, imageH, 3)
        gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
        fonts.orbeatsSans:drawTextAligned(menuTextString, textW*0.5+padding, padding, kTextAlignment.center)
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
    gfx.popContext()

    return img
end
local menuText <const> = cacheMenuText()

-- local rotatedPointer <const> = pointerImage:rotatedImage(-90)

-- Define vars
local init = false

local tutorialStarting = false

local ring = TutorialSelector(#menuItems)
local textWidth, textHeight, textX, textY
local padding <const> = 3
ring.beforeDrawFunc = function ()
    gfx.setLineWidth(1)
end
ring.itemDrawFunc = function (i, x, y)
    -- draw menu item names
    textWidth, textHeight = gfx.getTextSize(menuItemNames[i], fontFamilies.orbeatsSans)
    textX = x-textWidth*0.5
    textY = y-textHeight*0.5
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(textX-padding, textY-padding, textWidth+padding*2, textHeight+padding*2, 2)
    gfx.setColor(gfx.kColorBlack)
    gfx.drawRoundRect(textX-padding, textY-padding, textWidth+padding*2, textHeight+padding*2, 2)
    gfx.drawText(menuItemNames[i], textX, textY, fontFamilies.orbeatsSans)
    -- draw the pointer on the current selection
    if i == ring.selectionRounded then
        pointerImage:draw(textX, textY-17-padding*2)
    end
end
ring.radius = 100
ring.yRadius = 50
ring.x = screenWidth
ring.y = 450
local ringYRadiusTimer = tmr.new(0, ring.yRadius)
local ringYTimer = tmr.new(0, ring.y)

local leavingMenu = false
local fadeBlack = 1
local fadeWhite = 1

local sheen = Sheen()

local inputXTimer = tmr.new(0, 0, 0)
local drawInputPrompts = true
local promptTimer = tmr.new(0, 0, 0)
local startHideAnimation = true

local floating = 0



local function startAnim()
    ring.y = 450
    ringYTimer = replaceTimer(ringYTimer, 500, ring.y, screenHeight, ease.outBack)
    ring.yRadius = 50
    ringYRadiusTimer = replaceTimer(ringYRadiusTimer, 500, ring.yRadius, 150, ease.outBack)
    sheen:start()
    inputXTimer = replaceTimer(inputXTimer, animationTime, -0.1, 1, ease.outBack)
    startHideAnimation = true
end

function updateTutorialSelect()
    
    -- initialize animations
    if not init then
        startAnim()
        init = true
    end

    -- play bgm if not already
    playMenuMusic()

    -- update floating elements' animations
    floating += 0.025
    if floating == 1 then floating = 0 end
    
    -- check inputs
    -- check back inputs
    if downPressed or bPressed then
        if tutorialStarting then
            tutorialStarting = false
            ringYRadiusTimer = replaceTimer(ringYRadiusTimer, animationTime, ring.yRadius, 150, ease.outCubic)
            playSound(sfx.mid)
        else
            leavingMenu = true
            ringYRadiusTimer = replaceTimer(ringYRadiusTimer, animationTime, ring.yRadius, 50, ease.outCubic)
            ringYTimer = replaceTimer(ringYTimer, 500, ring.y, 450, ease.outCubic)
            playSound(sfx.low)
        end
    end
    -- check confirm inputs
    if upPressed or aPressed then
        if leavingMenu then
            leavingMenu = false
            ringYRadiusTimer = replaceTimer(ringYRadiusTimer, animationTime, ring.yRadius, 150, ease.outCubic)
            ringYTimer = replaceTimer(ringYTimer, 500, ring.y, screenHeight, ease.outBack)
            playSound(sfx.mid)
        else
            tutorialStarting = true
            ringYRadiusTimer = replaceTimer(ringYRadiusTimer, animationTime, ring.yRadius, 300, ease.outCubic)
            playSound(sfx.play)
        end
    end
    
    -- update the selector
    ring:update()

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

    -- check for leaving the menu
    if tutorialStarting then
        -- get the map file path
        local songTablePath = "tutorial/"..menuItems[ring.selectionRounded]..".json"
        -- check if the map exists, do nothing if not
        if not pd.file.exists(songTablePath) then
            songStarting = false
        else
            -- fade out and then load map
            if fadeWhite > 0 then
                fadeWhite -= 0.1
            else
                local tutorialData = json.decodeFile(pd.file.open("tutorial/songData.json"))
                local bpm = tutorialData.bpm
                local bpmChanges = tutorialData.bpmChanges
                local beatOffset = tutorialData.beatOffset
                if music:isPlaying() then
                    music:stop()
                end
                stopMenuMusic()
                tutorial = true
                local tutorialMusicFile = ("tutorial/"..menuItems[ring.selectionRounded])
                setUpSong(bpm, bpmChanges, beatOffset, tutorialMusicFile, songTablePath)
                tutorialStarting = false
                settings.tutorialPlayed = true
                pd.datastore.write(settings, "settings")
                init = false
                if menuItemNames[ring.selectionRounded] == comboTutorialName then comboTutorial = true end
                setGameMenuItems(true)
                return "song"
            end
        end
    elseif leavingMenu then
        -- go to destination
        if fadeBlack > 0 then
            fadeBlack -= 0.1
        else
            leavingMenu = false
            init = false
            return "menu"
        end
    else
        fadeBlack = 1
        fadeWhite = 1
    end

    return "tutorialSelect"
end

local yScale, ringSize
local iconFloat, iconX, iconY
local inputX
function drawTutorialSelect()

    -- draw background sheen
    sheen:draw()

    --draw planet
    ring.y = ringYTimer.value
    ring.yRadius = ringYRadiusTimer.value
    ring.radius = ring.yRadius*2
    gfx.setPattern(planetDither)
    gfx.fillCircleAtPoint(ring.x, ring.y, ring.yRadius)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(5)
    gfx.drawCircleAtPoint(ring.x, ring.y, ring.yRadius)

    -- draw ring
    gfx.setPattern(ringDither)
    yScale = 0.7
    ringSize = 30
    gfx.setLineWidth(6)
    gfx.drawEllipseInRect(ring.x-ring.radius-ringSize, ring.y-ring.yRadius-ringSize*yScale, (ring.radius+ringSize)*2, (ring.yRadius+ringSize*yScale)*2)
    ringSize = 20
    gfx.setLineWidth(2)
    gfx.drawEllipseInRect(ring.x-ring.radius-ringSize, ring.y-ring.yRadius-ringSize*yScale, (ring.radius+ringSize)*2, (ring.yRadius+ringSize*yScale)*2)
    ringSize = 10
    gfx.setLineWidth(10)
    gfx.drawEllipseInRect(ring.x-ring.radius-ringSize, ring.y-ring.yRadius-ringSize*yScale, (ring.radius+ringSize)*2, (ring.yRadius+ringSize*yScale)*2)
    ringSize = -10
    gfx.setLineWidth(14)
    gfx.drawEllipseInRect(ring.x-ring.radius-ringSize, ring.y-ring.yRadius-ringSize*yScale, (ring.radius+ringSize)*2, (ring.yRadius+ringSize*yScale)*2)
    ringSize = -25
    gfx.setLineWidth(5)
    gfx.drawEllipseInRect(ring.x-ring.radius-ringSize, ring.y-ring.yRadius-ringSize*yScale, (ring.radius+ringSize)*2, (ring.yRadius+ringSize*yScale)*2)

    -- draw floating icon
    iconFloat = sin(floating)*8
    iconX, iconY = pointFromEllipse(ring.x, ring.y, ring.radius*1.7, ring.yRadius*1.7, iconAngle-90)
    iconX -= iconCenterX
    iconY -= iconCenterY
    -- round the movement to 2s so the dither doesn't flicker
    iconX, iconY = pointToTwos(iconX, iconY)
    tutorialIcon:draw(iconX, iconY+iconFloat)
    -- draw the menu text
    menuText:draw(iconX+80, iconY-15)

    -- draw menu item icons
    ring:draw()

    
    -- draw the input prompts
    inputX = inputXTimer.value

    if drawInputPrompts then
        local padding = 3
        local roundedness = 3
        local inputY = 190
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
    if fadeWhite ~= 1 then
        gfx.setColor(gfx.kColorWhite)
        gfx.setDitherPattern(fadeWhite)
        gfx.fillRect(0, 0, screenWidth, screenHeight)
    end
end