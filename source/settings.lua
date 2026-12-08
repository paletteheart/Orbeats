
--#region Define constants
local pd = playdate
local gfx = pd.graphics
local tmr = pd.timer
local ease = pd.easingFunctions

local screenWidth <const> = 400
local screenHeight <const> = 240
local screenCenterX <const> = screenWidth / 2
local screenCenterY <const> = screenHeight / 2

local tabIcons <const> = {
    visuals = gfx.image.new("sprites/settingsTab1"),
    audio = gfx.image.new("sprites/settingsTab2"),
    system = gfx.image.new("sprites/settingsTab3"),
}
local tabIconW <const>, tabIconH <const> = tabIcons.system:getSize()
local tabIconCenter <const> = tabIconH*0.5

local checkboxFalse <const> = gfx.image.new("sprites/unchecked")
local checkboxTrue <const> = gfx.image.new("sprites/checked")

local audioOffsetDefault = 35
if pd.isSimulator then audioOffsetDefault = 0 end
local settingDefaults <const> = {
    -- system settings
    drawFps = false,
    audioOffset = audioOffsetDefault,
    intro = true, -- intro splash screens
    tips = true, -- hide the tips on the title screen

    -- visual settings
    particles = true,
    notePattern = 1,
    drawBg = true,
    drawSplash = true, -- combo splashes
    centerHitText = true,
    textFX = true,
    invertFX = true,
    moveFX = true, -- move orbit fx

    -- audio settings
    musicVolume = 1.0,
    sfxVolume = 1.0,
    toggleSfx = true,
    sfx = 2,


    -- song sorting
    songSorting = "bpm",
    favoritesFirst = true,
    favorites = {},

    -- mods
    oneButtonMode = false,
    noCrankMode = false,
    autoMode = false,
    preciseMode = false,
    damageMode = "normal", -- for normal/no fail/no misses
    speed = 1.0,


    -- misc
    tutorialPlayed = false,
}
audioOffsetDefault = nil

local numericSetting <const> = {
    notePattern = {
        integer = true,
        inc = 1,
        max = #notePatterns,
        min = 1
    },
    sfx = {
        integer = true,
        inc = 1,
        max = #sfx.hit,
        min = 1
    },
    musicVolume = {
        inc = 0.1,
        max = 1,
        min = 0
    },
    sfxVolume = {
        inc = 0.1,
        max = 1,
        min = 0
    },
}

local settingsOrder <const> = {
    system = {
        "drawFps",
        "intro",
        "tips",
        "audioOffset",
        "resetSave",
    },
    visuals = {
        "notePattern",
        "centerHitText",
        "drawSplash",
        "particles",
        "drawBg",
        "textFX",
        "invertFX",
        "moveFX",
    },
    audio = {
        "musicVolume",
        "sfxVolume",
        "sfx",
        "toggleSfx",
    },
}
local settingsWidth <const> = 200
local _width, settingsHeight <const> = gfx.getTextSize("|", fontFamilies.orbeatsSans)
local getSettingsTextImage = function (str)
    return gfx.imageWithText(str, settingsWidth-20, settingsHeight, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSans)
end
local settingsLabels <const> = {

    -- system settings
    drawFps = getSettingsTextImage("Framerate Display"),
    intro = getSettingsTextImage("Splash Screens"),
    tips = getSettingsTextImage("Title Screen Tips"),
    audioOffset = getSettingsTextImage("Change Audio Offset"),
    resetSave = getSettingsTextImage("Reset Save Data"),

    -- visual settings
    particles = getSettingsTextImage("Note Particles"),
    notePattern = getSettingsTextImage("Slide Note Pattern"),
    drawBg = getSettingsTextImage("Background FX"),
    drawSplash = getSettingsTextImage("Combo Splash"),
    centerHitText = getSettingsTextImage("Center Hit Info"),
    textFX = getSettingsTextImage("Text FX"),
    invertFX = getSettingsTextImage("Screen Inversions"),
    moveFX = getSettingsTextImage("Move the Orbit"),

    -- audio settings
    toggleSfx = getSettingsTextImage("Hit SFX"),
    sfx = getSettingsTextImage("Hit Sound"),
    musicVolume = getSettingsTextImage("Music Volume"),
    sfxVolume = getSettingsTextImage("SFX Volume"),

}

local tabOrder <const> = {
    "system",
    "visuals",
    "audio",
}
local tabLabels <const> = {
    visuals = gfx.imageWithText("visuals.", screenHeight, screenWidth, gfx.kColorClear, nil, nil, kTextAlignment.center, fonts.sinCos):rotatedImage(90),
    audio = gfx.imageWithText("audio.", screenHeight, screenWidth, gfx.kColorClear, nil, nil, kTextAlignment.center, fonts.sinCos):rotatedImage(90),
    system = gfx.imageWithText("general.", screenHeight, screenWidth, gfx.kColorClear, nil, nil, kTextAlignment.center, fonts.sinCos):rotatedImage(90),
}

local arcX <const> = screenWidth*0.85
local arcY <const> = screenHeight
local planetRadius <const> = 30
local arcStart <const>, arcEnd <const> = -10, 10
local arcNum <const> = 4

local marqueeStatelist <const> = {
    tabs = "Save and exit:"..char.b.."/"..char.left.." "..char.div.." Confirm:"..char.a.."/"..char.right.." "..char.div.." Scroll:"..char.up.."/"..char.ccw.."/"..char.down.."/"..char.cw.." "..char.div.." ",
    settings = "Back:"..char.b.."/"..char.left.." "..char.div.." Change:"..char.a.."/"..char.right.." "..char.div.." Scroll:"..char.up.."/"..char.ccw.."/"..char.down.."/"..char.cw.." "..char.div.." ",
    editing = "Confirm:"..char.b.."/"..char.a.." "..char.div.." Increase:"..char.up.."/"..char.right.."/"..char.cw.." "..char.div.." Decrease:"..char.down.."/"..char.left.."/"..char.ccw.." "..char.div.." ",
}
--#endregion

--#region Define variables
settings = pd.datastore.read("settings")
if settings == nil then
    settings = {}
end
for key, value in pairs(settingDefaults) do
    if settings[key] == nil then
        settings[key] = settingDefaults[key]
    end
end
pd.datastore.write(settings, "settings")

local settingsText = {}
local textXTimer = tmr.new(0, -100, -100)

local toMenu = false
local fadeOut = 1
local init = true

local column = "tabs"

local tabs = VerticalSelector(#tabOrder)
local settingsList = VerticalSelector(#settingsOrder[tabOrder[1]])

tabs.selectionChangeFunc = function ()
    playSound(sfx.tap)
    settingsList:setItemNumber(#settingsOrder[tabOrder[tabs.selectionRounded]])
    settingsList.selection = math.min(#settingsOrder[tabOrder[tabs.selectionRounded]], settingsList.selection)
end
tabs.beforeDrawFunc = function (x, y)
    if column ~= "tabs" then return end
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(x-2, y-2+(tabs.selection-1)*tabs.itemSpacing, tabIconW+4, tabIconH+4, 2)
end
tabs.itemDrawFunc = function (i, x, y)
    tabIcons[tabOrder[i]]:draw(x, y)
end
tabs.itemSpacing = tabIconH+4
tabs.centerItems = true
tabs.x = 4
tabs.y = screenCenterY
tabs.crankSensitivity = 1/90

settingsList.width = settingsWidth
settingsList.itemHeight = settingsHeight
local offset

local lx1, ly1, lx2, ly2
local valPercent
local r <const> = 8
local function drawKnob(val, min, max, x, y)
    valPercent = val/(max-min)
    gfx.setLineWidth(2)
    if not (trunc(val, 0.001) <= 0) then gfx.drawArc(x, y, r, 195, valPercent*320+195) end
    gfx.setLineWidth(1)
    lx1, ly1 = pointFromCircle(x, y, r, valPercent*320+105)
    lx2, ly2 = pointFromCircle(x, y, r*0.4, valPercent*320+105)
    gfx.drawLine(lx1, ly1, lx2, ly2)
    gfx.setLineWidth(0)
    gfx.drawCircleAtPoint(x, y, r*0.4)
end

local highlightX, highlightW
settingsList.beforeDrawFunc = function (x, y)
    offset = round(settingsList.itemSpacing*(settingsList.selection-settingsList.selectionRounded))

    if column ~= "settings" and column ~= "editing" then return end

    gfx.setColor(gfx.kColorWhite)
    highlightX = settingsList.x-2
    highlightW = settingsList.width+4
    if column == "editing" then
        highlightX = settingsList.x+settingsList.width-18-2
        highlightW = 18+4
    end
    gfx.fillRoundRect(highlightX, settingsList.y-settingsList.itemSpacing*0.5, highlightW, settingsList.itemSpacing, 2)
end

local currentSetting, currentSettingType
settingsList.itemDrawFunc = function (i, x, y)
    currentSetting = settingsOrder[tabOrder[tabs.selectionRounded]][i]

    gfx.setImageDrawMode(gfx.kDrawModeNXOR)
    settingsLabels[currentSetting]:draw(x, y-(settingsList.itemHeight*0.5)-offset)

    if currentSetting == "resetSave" or currentSetting == "audioOffset" then
        gfx.setImageDrawMode(gfx.kDrawModeCopy)
        return
    end

    currentSettingType = type(settings[currentSetting])
    if currentSettingType == "boolean" then
        gfx.setImageDrawMode(gfx.kDrawModeXOR)
        if settings[currentSetting] then
            checkboxTrue:drawAnchored(x+settingsList.width, y-offset, 1.0, 0.5)
        else
            checkboxFalse:drawAnchored(x+settingsList.width, y-offset, 1.0, 0.5)
        end
    elseif currentSettingType == "number" then
        if currentSetting == "musicVolume" or currentSetting == "sfxVolume" then
            gfx.setColor(gfx.kColorXOR)
            drawKnob(settings[currentSetting], numericSetting[currentSetting].min, numericSetting[currentSetting].max, x+settingsList.width-settingsList.itemHeight*0.5, y-offset)
        else
            gfx.drawTextInRect(tostring(settings[currentSetting]), x+settingsList.width-settingsList.itemHeight, y-(settingsList.itemHeight*0.5)-offset, settingsList.itemHeight, settingsList.itemHeight, nil, nil, kTextAlignment.center, fonts.orbeatsSans)
        end
    end
    
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

settingsList.selectionChangeFunc = function ()
    playSound(sfx.click)
end
settingsList.itemSpacing = settingsList.itemHeight+4
settingsList.moveItems = true
settingsList.x = tabIconW+16
settingsList.y = screenCenterY
settingsList.crankSensitivity = 1/90
settingsList.quickNav = true
settingsList.loops = false
settingsList.active = false

local selectedSetting = settingsOrder[tabOrder[tabs.selectionRounded]][settingsList.selectionRounded]

local arcRadiusTimer = tmr.new(0, 0, 0)

local marquee = TextMarquee(marqueeStatelist, fonts.orbeatsSans)
marquee.y = 2
marquee.beforeDrawFunc = function (_width, height)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, marquee.y-2, screenWidth, height+4)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    gfx.drawLine(0, marquee.y+height+2, screenWidth, marquee.y+height+2)
end
marquee:setState(column)

local inputXTimer = tmr.new(0, 0, 0)
--#endregion

--#region Local functions
local function readSettings()

    settingsText = {}
    
    for i=1,#settingsOrder do
        if type(settings[settingsOrder[i]]) == "boolean" then
            if settings[settingsOrder[i]] then
                table.insert(settingsText, settingsLabels[settingsOrder[i]]..settingsLabels.on)
            else
                table.insert(settingsText, settingsLabels[settingsOrder[i]]..settingsLabels.off)
            end
        elseif type(settings[settingsOrder[i]]) == "number" or type(settings[settingsOrder[i]]) == "string" then
            table.insert(settingsText, settingsLabels[settingsOrder[i]]..settings[settingsOrder[i]])
        else
            table.insert(settingsText, settingsLabels[settingsOrder[i]])
        end
    end
end

local function resetAnim()
    marquee:stop()
    textXTimer = replaceTimer(textXTimer, 0, -100, -100)
    arcRadiusTimer = replaceTimer(arcRadiusTimer, 0, 0, 0)
    inputXTimer = replaceTimer(inputXTimer, 0, 0, 0)
end

local function startAnim()
    marquee:start()
    textXTimer = replaceTimer(textXTimer, animationTime, -100, 0, ease.outBack)
    arcRadiusTimer = replaceTimer(arcRadiusTimer, 1000, 0, screenHeight/arcNum)
    arcRadiusTimer.repeats = true
    inputXTimer = replaceTimer(inputXTimer, animationTime, 0, 1, ease.outBack)
end

local selectedType
local tempValue, oldValue
local settingCrankSensitivity = 1/60
local function editSetting()
    selectedSetting = settingsOrder[tabOrder[tabs.selectionRounded]][settingsList.selectionRounded]
    selectedType = type(settings[selectedSetting])

    if selectedType == "number" then
        if bPressed or aPressed then
            column = "settings"
            marquee:setState(column)
            settingsList.active = true
            tempValue = nil
            playSound(sfx.high)
            return
        end

        if tempValue == nil then
            tempValue = settings[selectedSetting]
            oldValue = tempValue
        end

        if leftPressed or downPressed then
            settings[selectedSetting] -= numericSetting[selectedSetting].inc
            tempValue -= numericSetting[selectedSetting].inc
        end
        if rightPressed or upPressed then
            settings[selectedSetting] += numericSetting[selectedSetting].inc
            tempValue += numericSetting[selectedSetting].inc
        end

        if numericSetting[selectedSetting].integer then
            tempValue += crankChange*settingCrankSensitivity*numericSetting[selectedSetting].inc
            settings[selectedSetting] = math.floor(tempValue)
        else
            settings[selectedSetting] += crankChange*settingCrankSensitivity*numericSetting[selectedSetting].inc
            if selectedSetting == "musicVolume" then setMenuMusicVolume(1) end -- refresh the music volume with the new global settings
        end

        tempValue = clamp(tempValue, numericSetting[selectedSetting].min, numericSetting[selectedSetting].max)
        settings[selectedSetting] = clamp(settings[selectedSetting], numericSetting[selectedSetting].min, numericSetting[selectedSetting].max)

        
        if numericSetting[selectedSetting].integer and oldValue ~= settings[selectedSetting] then
            oldValue = settings[selectedSetting]
            if selectedSetting == "sfx" then
                playSound(sfx.hit[settings.sfx])
            else
                playSound(sfx.click)
            end
        end
    end
end
--#endregion

--#region Global functions
function updateSettings()

    -- init settings menu
    if init then
        settings = pd.datastore.read("settings")
        readSettings()
        startAnim()
        init = false
    end
    
    -- check inputs
    if column == "editing" then
        editSetting()
    else
        if bPressed or leftPressed then
            if column == "tabs" then
                toMenu = true
                playSound(sfx.low)
            else
                column = "tabs"
                marquee:setState(column)
                tabs.active = true
                settingsList.active = false
                playSound(sfx.mid)
            end
        end
        if aPressed or rightPressed then
            if column == "tabs" then
                column = "settings"
                marquee:setState(column)
                tabs.active = false
                settingsList.active = true
                playSound(sfx.high)
            else
                selectedSetting = settingsOrder[tabOrder[tabs.selectionRounded]][settingsList.selectionRounded]
                -- if resetting the save, go to that menu immediately
                if selectedSetting == "resetSave" then return "reset" end
                -- if setting the audio offset, go to that menu immediately
                if selectedSetting == "audioOffset" then return "settings" end
                -- if changing a bool, do that
                if type(settings[selectedSetting]) == "boolean" then
                    settings[selectedSetting] = not settings[selectedSetting]
                else
                    column = "editing"
                    marquee:setState(column)
                    settingsList.active = false
                end

                if selectedSetting == "sfx" then
                    playSound(sfx.hit[settings.sfx])
                else
                    playSound(sfx.click)
                end
            end
        end
    end
    
    if column == "tabs" then
        tabs:update()
    else
        settingsList:update()
    end
    -- check if we're going back to the menu
    if toMenu then
        if fadeOut > 0 then
            fadeOut -= 0.1
        else
            toMenu = false
            fadeOut = 1
            init = true
            settingSelection = 1
            resetAnim()
            pd.datastore.write(settings, "settings")
            return "menu"
        end
    end

    return "settings"
end

local tabsBgPattern <const> = {0x0, 0x22, 0x0, 0x88, 0x0, 0x22, 0x0, 0x88}
function drawSettings()

    -- draw settings column
    settingsList:draw()

    -- draw tab name
    gfx.setImageDrawMode(gfx.kDrawModeFillWhite)
    tabLabels[tabOrder[tabs.selectionRounded]]:drawAnchored(264, screenHeight-4, 0.5, 1.0)
    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- draw the example Slide note
    local arcRadius
    gfx.setPattern(notePatterns[settings.notePattern])
    for i=1,arcNum do
        arcRadius = arcRadiusTimer.value+(screenHeight/arcNum)*(i-1)
        gfx.setLineWidth(5*(arcRadius/screenHeight))
        gfx.drawArc(arcX, arcY, arcRadius, arcStart, arcEnd)
    end
    -- draw the planet the Slide note is coming from
    gfx.fillCircleAtPoint(arcX, arcY, planetRadius)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    gfx.drawCircleAtPoint(arcX, arcY, planetRadius)

    -- draw the input prompts marquee
    marquee:draw()

    -- draw the tabs column
    gfx.setPattern(tabsBgPattern)
    gfx.fillRect(0, 0, tabIconW+8, screenHeight)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(2)
    gfx.drawLine(tabIconW+9, 0, tabIconW+9, screenHeight)
    tabs:draw()

    -- local padding = 3
    -- local roundedness = 3
    -- local inputY = 3
    -- inputX = inputXTimer.value
    -- -- draw the right prompts
    -- -- draw the scroll prompt
    -- inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.scroll, fontFamilies.orbeatsSans)
    -- inputXScaled = screenWidth-inputX*(inputTextWidth+padding*2)
    -- gfx.setColor(gfx.kColorWhite)
    -- gfx.fillRoundRect(inputXScaled, inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
    -- gfx.setColor(gfx.kColorBlack)
    -- gfx.setLineWidth(2)
    -- gfx.drawRoundRect(inputXScaled, inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
    -- gfx.drawText(inputText.scroll, inputXScaled+padding, inputY+padding, fontFamilies.orbeatsSans)
    -- -- draw the select prompt
    -- inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.select, fontFamilies.orbeatsSans)
    -- inputXScaled = screenWidth-inputX*(inputTextWidth+padding*2)
    -- gfx.setColor(gfx.kColorWhite)
    -- gfx.fillRoundRect(inputXScaled, inputTextHeight+padding*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
    -- gfx.setColor(gfx.kColorBlack)
    -- gfx.setLineWidth(2)
    -- gfx.drawRoundRect(inputXScaled, inputTextHeight+padding*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
    -- gfx.drawText(inputText.select, inputXScaled+padding, inputY+inputTextHeight+padding*3, fontFamilies.orbeatsSans)
    -- -- draw the save prompt
    -- inputTextWidth, inputTextHeight = gfx.getTextSize(inputText.save, fontFamilies.orbeatsSans)
    -- inputXScaled = screenWidth-inputX*(inputTextWidth+padding*2)
    -- gfx.setColor(gfx.kColorWhite)
    -- gfx.fillRoundRect(inputXScaled, (inputTextHeight+padding*2)*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
    -- gfx.setColor(gfx.kColorBlack)
    -- gfx.setLineWidth(2)
    -- gfx.drawRoundRect(inputXScaled, (inputTextHeight+padding*2)*2+inputY, inputTextWidth+padding*2, inputTextHeight+padding*2, roundedness)
    -- gfx.drawText(inputText.save, inputXScaled+padding, inputY+inputTextHeight*2+padding*5, fontFamilies.orbeatsSans)

    -- draw the fade out
    if fadeOut ~= 1 then
        gfx.setColor(gfx.kColorBlack)
        gfx.setDitherPattern(fadeOut)
        gfx.fillRect(0, 0, screenWidth, screenHeight)
    end
end
--#endregion