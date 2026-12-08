
--import note classes
import "notes/note"
import "notes/flipnote"
import "notes/slidenote"
import "notes/releasenote"

--#region Define constants

--#region Shorthands
local pd <const> = playdate
local gfx <const> = pd.graphics
local menu <const> = pd.getSystemMenu()
local ease <const> = pd.easingFunctions
local tableInsert <const> = table.insert
local tableRemove <const> = table.remove
local mathMax <const> = math.max
local mathMin <const> = math.min
local mathAbs <const> = math.abs
local mathFloor <const> = math.floor
local mathCeil <const> = math.ceil
--#endregion

local screenWidth <const> = 400
local screenHeight <const> = 240
local screenCenterX <const> = screenWidth / 2
local screenCenterY <const> = screenHeight / 2

-- Accessibility
local reduceFlashing <const> = pd.getReduceFlashing()

-- Player cursor cache
local cursorRadius <const> = 8
local function cachePlayerCursors()
    local imgSize = cursorRadius*2+2 -- +2 for the line weight
    local imgCenter = imgSize*0.5
    local img = gfx.image.new(imgSize, imgSize)
    local cursorLine = gfx.kColorBlack
    local cursorFill = gfx.kColorWhite
    local bulge = 2
    local imgtable = gfx.imagetable.new(2)

    -- normal cursor state
    gfx.pushContext(img)
        gfx.setColor(cursorFill)
        gfx.fillCircleAtPoint(imgCenter, imgCenter, cursorRadius)
        gfx.setColor(cursorLine)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(imgCenter, imgCenter, cursorRadius)
    gfx.popContext()
    imgtable:setImage(1, img)


    imgSize = (cursorRadius+bulge)*2+2 -- +2 for the line weight
    imgCenter = imgSize*0.5
    local img2 = gfx.image.new(imgSize, imgSize)

    -- pressed cursor state
    gfx.pushContext(img2)
        gfx.setColor(cursorFill)
        gfx.fillCircleAtPoint(imgCenter, imgCenter, cursorRadius+bulge)
        gfx.setColor(cursorLine)
        gfx.setLineWidth(2)
        gfx.drawCircleAtPoint(imgCenter, imgCenter, cursorRadius+bulge)
    gfx.popContext()
    imgtable:setImage(2, img2)

    return imgtable
end
local cursor <const> = cachePlayerCursors()

-- Orbit animation cache
local pulseDepth <const> = 3
local orbitRadius <const> = 110
local function cacheOrbitImages()
    local simBPS = 1 -- beats per second in the simulation
    local simBeat = 0
    local simPulse = 0
    local frames = simBPS*pd.display.getRefreshRate()
    local cache = gfx.imagetable.new(frames)
    local lineThickness = 5
    local pulseLength = 17
    
    for i=1,frames do
        -- simulate the beat
        simBeat = (i-1)*(1/frames)

        -- simulate the pulsing with the beat.
        if i == 1 then
            simPulse = pulseDepth
        else
            simPulse = math.max(simPulse-1, 0)
        end
        
        -- create the image
        local orbitSize = orbitRadius-simPulse
        local imgSize = orbitSize*2+lineThickness
        local imgCenter = imgSize*0.5
        local img = gfx.image.new(imgSize, imgSize)

        -- draw to the image
        gfx.pushContext(img)
            --draw the orbit
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(imgCenter, imgCenter, orbitSize)
            gfx.setColor(gfx.kColorBlack)
            gfx.setDitherPattern(0.75)
            gfx.setLineWidth(lineThickness)
            gfx.drawCircleAtPoint(imgCenter, imgCenter, orbitSize)

            --draw the orbit pulse
            gfx.setColor(gfx.kColorBlack)
            gfx.setDitherPattern(0.75+0.25*(simBeat%1))
            gfx.setLineWidth(lineThickness*(1-simBeat%1))
            gfx.drawCircleAtPoint(imgCenter, imgCenter, orbitRadius-pulseDepth-pulseLength*(simBeat%1))
        gfx.popContext()

        -- add to the imagetable
        cache:setImage(i, img)
    end
    return cache
end
local orbitAnim <const> = cacheOrbitImages()

-- Background animation cache
local bgImageTable <const> = gfx.imagetable.new("sprites/bg")
local bgAnim <const> = gfx.animation.loop.new(10, bgImageTable)

-- Note constants
local missedNoteRadius <const> = 140 -- the radius where notes get deleted
local hitForgiveness <const> = 25 -- the distance from the orbit radius from which you can still hit notes
local maxNoteScore <const> = 100 --the max score you can get from a note
local perfectDistance <const> = 12 -- the distance from the center of a note or from the exact orbit radius where you can still get a perfect note
local noteCap <const> = 10 -- the max amount of notes that will be updated per frame

-- Combo text cache
local comboText <const> = gfx.imageWithText("Combo:", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSans)
local comboTextWidth <const>, comboTextHeight <const> = comboText:getSize()

-- Hit text constants
local hitTextTime <const> = 15
local hitText <const> = {
    perfect = gfx.imageWithText("Perfect", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall),
    great = gfx.imageWithText("Great", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall),
    good = gfx.imageWithText("Good", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall),
    ok = gfx.imageWithText("Ok", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall),
    miss = gfx.imageWithText("Miss", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall),
    punc = gfx.imageWithText("!", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall),
    catch = gfx.imageWithText("Catch", 50, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall)
}

-- Tutorial exit text cache
local exitText <const> = gfx.imageWithText("Press ⊙ to exit.", 100, 50, gfx.kColorClear, nil, oops, kTextAlignment.left, fonts.orbeatsSmall)
local exitTextW <const> = exitText:getSize()

-- Misc constants
local minimumCombo <const> = 5

--#endregion

--#region Define variables

-- System variables
toMenu = false
restart = false
tutorial = false
comboTutorial = false
local p = Particle()

-- Orbit variables
local orbitCenterX = screenCenterX
local orbitCenterY = screenCenterY

local pulse = 0

-- Player variables
local cursorX = orbitCenterX + orbitRadius
local cursorY = orbitCenterY
local cursorPos = crankPos
local cursorFlipped = false
local flipTrail = 0
local flipPos = 0
local maxHealth <const> = 100
local health = maxHealth
local noteDamage = maxHealth*0.2
disableHeal = false
disableDamage = false
failed = false

-- Song variables
local songTable = {}
local songBpm = 130
perfectHits = 0
hitNotes = 0
missedNotes = 0
notesLeft = 0
local fadeOut = 1
local fadeIn = 0
local beatOffset = 0 -- a value to slightly offset the beat until it looks like it's perfectly on beat
restartTable = {}
restartTable.tablePath = ""
restartTable.bpm = songBpm
restartTable.bpmChanges = {}
restartTable.beatOffset = beatOffset
restartTable.musicFilePath = ""
songEnded = false
local bpmChanges = {}

-- Score display variables
score = 0
local hitTextTimer = 0
local hitTextDisplay = hitText.miss
local hitScoreDisplay = 0
local hitTextX = screenCenterX
local hitTextY = screenCenterY
local showHitScore = false

-- Combo variables
local combo = 0
largestCombo = 0
local splashText = 0
local splashTimer = 0
local splashTime = 30

-- Music variables
music = pd.sound.fileplayer.new()
local musicTime = 0
local currentBeat = 0
local fakeCurrentBeat = 0
local lastBeat = 0 -- is only used for the pulses right now
local referenceTime = 0 -- used to calculate the current beat in music with changing bpm
local referenceBeat = 0 -- used to represent how many beats came before a bpm change
local startTime = pd.sound.getCurrentTime()

-- Note variables   
noteInstances = {}
local notePool = {}
local notesKilled = 0
local lastNoteChecked = -8 -- used for determining if any notes would be skipped in the hit checks
local currentMaxPoints = maxNoteScore

-- Effects variables
local invertedScreen = false
local textInstances = {}
local oldOrbitCenterX = orbitCenterX -- used for animating orbit movement
local oldOrbitCenterY = orbitCenterY -- used for animating orbit movement
local lastMovementBeatX = 0 -- used for animating the orbit movement
local lastMovementBeatY = 0 -- used for animating the orbit movement

--#endregion

--#region Local functions

local function isBeforeSong()
    if fakeCurrentBeat < 0 then return true else return false end
end

--#region Stat handling
local function incrementCombo()
    if settings.autoMode then return end
    combo += 1
    if combo > largestCombo then largestCombo = combo end

    if combo % 25 == 0 and combo > 0 then
        splashText = combo
        splashTimer = splashTime
    end
end

local function breakCombo()
    -- if combo >= minimumCombo and settings.toggleSfx then playSound(sfx.combo_break) end
    combo = 0
end

local function incrementHitNotes(perfect)
    if settings.autoMode then return end
    if perfect then perfectHits += 1 end
    hitNotes += 1
end

local function dealDamage()
    if disableDamage or health == 0 then return end
    health -= noteDamage
    health = mathMax(0, health)
end

local function healDamage()
    if disableHeal or health == maxHealth then return end
    health += noteDamage*0.5
    health = mathMin(maxHealth, health)
end
--#endregion

local trailX, trailY, trailRadius
local tangentStartX, tangentStartY, tangentEndX, tangentEndY, pointX, pointY
local trailLength <const> = orbitRadius*2
local invertedTrailLength <const> = 1/trailLength
local function flipCursor()
    cursorFlipped = not cursorFlipped
    -- set the trail behind the cursor when you flip
    flipTrail = trailLength
    flipPos = cursorPos
    trailX, trailY = pointFromCircle(orbitCenterX, orbitCenterY, orbitRadius, flipPos-270)
    trailRadius = (flipTrail*invertedTrailLength)*cursorRadius
    tangentStartX, tangentStartY = pointFromCircle(trailX, trailY, trailRadius, flipPos+180)
    tangentEndX, tangentEndY = pointFromCircle(trailX, trailY, trailRadius, flipPos)
end

--#region Hit text handling
local function updateHitTextPos(position)
    if not settings.centerHitText and not tutorial and not settings.autoMode then return end -- escape if not centering the text
    hitTextX, hitTextY = pointFromCircle(orbitCenterX, orbitCenterY,  20, position+90)
end

local function updateHitTextDisplay(hitScore)
    hitScoreDisplay = hitScore
    if hitScore < currentMaxPoints*0.5 then
        -- up the missed note score and break combo
        breakCombo()
        missedNotes += 1
        hitTextDisplay = hitText.miss
        -- lower health
        dealDamage()
    elseif hitScore < currentMaxPoints*0.65 then
        hitTextDisplay = hitText.ok
    elseif hitScore < currentMaxPoints*0.75 then
        hitTextDisplay = hitText.good
    elseif hitScore == currentMaxPoints then
        hitTextDisplay = hitText.perfect
    else
        hitTextDisplay = hitText.great
    end
end

local function drawHitText(x, y, bgCol)
    if settings.autoMode then return end
    local hitTextWidth, hitTextHeight = hitTextDisplay:getSize()
    local totalHitWidth
    -- local showScore = hitTextDisplay ~= hitText.perfect and hitTextDisplay ~= hitText.miss
    if hitTextTimer > 0 then
        local offsetY = 0
        if hitTextTimer == hitTextTime then
            offsetY = -2
        end

        if settings.centerHitText or tutorial then
            local hitScoreWidth = gfx.getTextSize(hitScoreDisplay, fontFamilies.orbeatsSmall)
            local hitPuncWidth
            if showHitScore then
                totalHitWidth = hitTextWidth+hitScoreWidth+1
            else
                hitPuncWidth = hitText.punc:getSize()
                totalHitWidth = hitTextWidth+hitPuncWidth+1
            end

            gfx.setColor(bgCol)
            gfx.fillRoundRect(x-totalHitWidth*0.5-1, y-hitTextHeight*0.5-1+offsetY, totalHitWidth+2, hitTextHeight+2, 2)

            if showHitScore then
                hitTextDisplay:drawCentered(x-(hitScoreWidth*0.5), y+offsetY)
                drawTextCentered(hitScoreDisplay, x+(hitTextWidth*0.5)+1, y+offsetY, fontFamilies.orbeatsSmall)
            else
                hitTextDisplay:drawCentered(x-(hitPuncWidth*0.5), y+offsetY)
                hitText.punc:drawCentered(x+(hitTextWidth*0.5)+1, y+offsetY)
            end
        else
            if showHitScore then
                hitTextDisplay:draw(x, y+offsetY)
                gfx.drawText(hitScoreDisplay, x+hitTextWidth+1, y+offsetY, fontFamilies.orbeatsSmall)
            else
                hitTextDisplay:draw(x, y+offsetY)
                hitText.punc:draw(x+hitTextWidth+1, y+offsetY)
            end
        end

        hitTextTimer -= 1
    end
end
--#endregion

--#region Note handling
local function getHitScore(noteDistance)
    if noteDistance <= perfectDistance then
        return currentMaxPoints
    end
    return mathFloor((currentMaxPoints/(1+((noteDistance-perfectDistance)/(hitForgiveness-perfectDistance)))))
end

local isPerfect = false
local function killNote(noteIndex)
    -- add the score if killing a hold note
    if noteInstances[noteIndex].duration ~= 0 and noteInstances[noteIndex].startRadius ~= nil then
        -- check if the initial timing was perfect
        local hitScore
        local endBeat = noteInstances[noteIndex].hitBeat + noteInstances[noteIndex].duration
        local percentHit = 1-mathMax((endBeat-noteInstances[noteIndex].finishBeat), 0)/noteInstances[noteIndex].duration
        if noteInstances[noteIndex].startRadius == orbitRadius then
            -- check if the end is within perfect distance
            if noteInstances[noteIndex].endRadius >= orbitRadius-perfectDistance then
                hitScore = currentMaxPoints
                score += currentMaxPoints
                isPerfect = true
                showHitScore = false
            else
                hitScore = mathFloor(currentMaxPoints*percentHit)
                score += hitScore
                isPerfect = false
                hitScoreDisplay = hitScore
                showHitScore = true
            end
        else
            -- check if the end is within the perfect distance
            if noteInstances[noteIndex].endRadius >= orbitRadius-perfectDistance then
                hitScore = mathFloor(getHitScore(mathAbs(orbitRadius-noteInstances[noteIndex].startRadius)))
            else
                hitScore = mathFloor(getHitScore(mathAbs(orbitRadius-noteInstances[noteIndex].startRadius))*percentHit)
            end
            score += hitScore
            hitScoreDisplay = hitScore
            showHitScore = true
        end
        incrementHitNotes(isPerfect)
        hitTextTimer = hitTextTime
        updateHitTextDisplay(hitScore)
        if hitScore >= 50 then incrementCombo() end
    end
    -- flip the cursor if playing in one button mode and killing a flip note
    if settings.oneButtonMode and noteInstances[noteIndex].className and not settings.noCrankMode == "FlipNote" then
        flipCursor()
    end
    tableInsert(notePool, noteInstances[noteIndex])
    tableRemove(noteInstances, noteIndex)
    notesKilled += 1
end

local function isCursorWithinNote(startAngle, endAngle)
    return (cursorPos > startAngle and cursorPos < endAngle) or (cursorPos+360 > startAngle and cursorPos+360 < endAngle) or (cursorPos-360 > startAngle and cursorPos-360 < endAngle)
end

local function spawnParticles(x, y, dir, amount)
    p:moveTo(x, y)
    p:setSpread(mathFloor(dir-90), mathCeil(dir+90))
    p:add(amount)
end

local startAngle, endAngle
local noteDistance, hitScore
local function checkNoteHit(noteIndex, note, trigger, alwaysPerfect)

    -- set this as the last checked note
    lastNoteChecked = mathMax(note.hitBeat, lastNoteChecked)

    -- check if the cursor position is within the note
    if not settings.noCrankMode and not isCursorWithinNote(note:getNoteAngles()) then
        return false
    end
    -- check that the trigger is met (or if autoMode)
    if not trigger and not settings.autoMode then return false end

    -- note is hit

    hitTextTimer = hitTextTime
    updateHitTextPos(note.hitPos)

    -- if alwaysPerfect, then skip calculating score
    if alwaysPerfect then
        --remove note if a short note, begin hitting if a long note
        if note.endRadius == note.radius then
            score += currentMaxPoints
            killNote(noteIndex)
            hitTextDisplay = hitText.perfect
            showHitScore = false
            isPerfect = true
        else
            note:beginHitting(orbitRadius, true)
            hitTextDisplay = hitText.perfect
            showHitScore = false
            isPerfect = false
        end
    else  
        --figure out how many points you get
        noteDistance = mathAbs(orbitRadius-note.radius)

        if note.endRadius == note.radius then
            -- if you hit it perfectly as it reaches the orbit, score the max points. Otherwise, you score less and less, down to the furthest from the orbit
            -- you can be, which scores half max points.
            if noteDistance <= perfectDistance then
                score += currentMaxPoints
                hitTextDisplay = hitText.perfect
                isPerfect = true
                showHitScore = false
            else
                -- this equation calculates the amount of points you get (between 100 and 50) proportional to the where the noteDistance is between the perfectDistance and the hitForgiveness
                -- Probably don't mess with this equation
                hitScore = getHitScore(noteDistance)
                score += hitScore
                isPerfect = false
                updateHitTextDisplay(hitScore)
                showHitScore = true
            end

            killNote(noteIndex)
        else
            -- no points are scored when you first hit a long note, the points are added when you finish hitting it
            -- check if you're resuming/'catching' the note
            if note.startRadius == nil then
                if noteDistance <= perfectDistance then
                    hitTextDisplay = hitText.perfect
                    showHitScore = false
                    note:beginHitting(orbitRadius, true)
                else
                    hitScore = getHitScore(noteDistance)
                    updateHitTextDisplay(hitScore)
                    showHitScore = false
                    note:beginHitting(orbitRadius, false)
                end
            else
                -- if it's a catch, resume hitting
                hitTextDisplay = hitText.catch
                showHitScore = false
                note:resumeHitting(orbitRadius)
            end

        end
    end
    -- up your health
    healDamage()
    -- create particles
    if settings.particles then
        if settings.noCrankMode then cursorX, cursorY = pointFromCircle(orbitCenterX, orbitCenterY, orbitRadius, note.currentPos-90) end
        spawnParticles(cursorX, cursorY, note.currentPos, 5)
    end
    
    if note.finishBeat == nil then
        -- up the hit note score and combo counter
        incrementHitNotes(isPerfect)
        incrementCombo()
        -- play sfx
        if settings.toggleSfx then
            playSound(sfx.hit[settings.sfx])
        end
    end

    return true
end

local function spawnNote(noteType, spawnBeat, hitBeat, speed, width, position, spin, duration)
    -- if we're in precise mode, shrink note widths
    if settings.preciseMode then
        if width < 360 and width > 10 then width = mathMax(10, width*0.5) end
    end
    -- test if a note of this type is already in the pool
    local newNote
    for i=#notePool,1,-1 do
        -- if so, move it from the pool
        if notePool[i].className == noteType then
            newNote = notePool[i]
            tableRemove(notePool, i)
            -- redefine the pool note's attributes to fit the new note
            newNote:init(spawnBeat, hitBeat, speed, width, position, spin, duration)
            break
        end
    end

    -- if not, create a note
    if newNote == nil then
        if noteType == "FlipNote" then
            newNote = FlipNote(spawnBeat, hitBeat, speed, width, position, spin, duration)
        elseif noteType == "SlideNote" then
            newNote = SlideNote(spawnBeat, hitBeat, speed, width, position, spin, duration)
        elseif noteType == "ReleaseNote" then
            newNote = ReleaseNote(spawnBeat, hitBeat, speed, width, position, spin, duration)
        else
            newNote = Note(spawnBeat, hitBeat, speed, width, position, spin, duration)
        end
    end

    -- add new note to noteInstances
    tableInsert(noteInstances, newNote)
end

local function updateLongNote(note, noteIndex)
    local endBeat = note.hitBeat + note.duration
    local workingBeat
    if isBeforeSong() then
        workingBeat = fakeCurrentBeat
    else
        workingBeat = currentBeat
    end

    if (settings.noCrankMode or isCursorWithinNote(note:getNoteAngles())) and (buttonHeld or settings.autoMode) then
        -- continue hitting note
        if settings.particles then
            if settings.noCrankMode then cursorX, cursorY = pointFromCircle(orbitCenterX, orbitCenterY, orbitRadius, note.currentPos-90) end
            spawnParticles(cursorX, cursorY, note.currentPos, 1)
        end
        -- check if the end has passed the orbit
        if note.endRadius >= orbitRadius then
            updateHitTextPos(note.hitPos)
            note:finishHitting(endBeat)
            killNote(noteIndex)
        end
    else
        updateHitTextPos(note.hitPos)
        -- check if you're within the window of forgiveness
        if (note.endRadius >= orbitRadius-hitForgiveness) then
            if note.endRadius >= orbitRadius-perfectDistance then
                note:finishHitting(endBeat)
            else
                note:finishHitting(workingBeat)
            end
            killNote(noteIndex)
        else
            note:finishHitting(workingBeat)
        end
    end
end

local function updateNotes()
    local closestNotes = {}
    local hittingNotes = {} -- only for hold notes you're currently hitting
    local catchableNotes = {} -- only for hold notes that could potentially be caught
    local closestNoteBeat
    local deathQueue = {}
    notesKilled = 0

    -- if the music isn't playing, fake the beat
    local workingBeat
    if isBeforeSong() then
        workingBeat = fakeCurrentBeat
    else
        workingBeat = currentBeat
    end

    -- check if any notes should be killed, and if not, if they are the closest to the current beat
    for i = 1, #noteInstances do
        -- cap the notes updated
        if i > noteCap then break end
        local note = noteInstances[i]

        -- update the note
        note:update(workingBeat, orbitRadius)
        -- check if the note should be removed. if not, get the distance from the fake current beat, and check if it's closer than all other notes
        if note.radius >= missedNoteRadius then
            tableInsert(deathQueue, i)
            -- if not a held note, miss the note
            if note.startRadius == nil then
                -- up the missed note score
                breakCombo()
                missedNotes += 1
                hitTextDisplay = hitText.miss
                hitTextTimer = hitTextTime
                updateHitTextPos(note.hitPos)
                showHitScore = false
                -- lower health
                dealDamage()
            end
        elseif note.hitting then -- check if you're already hitting it
            tableInsert(hittingNotes, i)
        elseif note.finishBeat ~= nil then -- check if it's a hold note that's been dropped
            tableInsert(catchableNotes, i)
        elseif closestNoteBeat == nil then -- check if no other notes have been checked yet
            closestNotes = {i}
            closestNoteBeat = workingBeat-note.hitBeat
        elseif mathAbs(workingBeat-note.hitBeat) == mathAbs(closestNoteBeat) then -- check if this note is the same distance from the orbit
            if workingBeat-note.hitBeat < closestNoteBeat then -- check if it's early or late, and hit the late one
                closestNotes = {i}
                closestNoteBeat = workingBeat-note.hitBeat
            elseif workingBeat-note.hitBeat == closestNoteBeat then
                tableInsert(closestNotes, i)
            end
        elseif mathAbs(workingBeat-note.hitBeat) < mathAbs(closestNoteBeat) then -- check if this note is a shorter distance from the orbit
            if mathAbs(closestNoteBeat)+workingBeat > lastNoteChecked then tableInsert(closestNotes, i) else closestNotes = {i} end -- don't reset the list of notes to check if they would be skipped
            closestNoteBeat = workingBeat-note.hitBeat
        end
    end
    
    -- check if the closest notes to the current beat are hit or not
    for i = #closestNotes, 1, -1 do
        local note = noteInstances[closestNotes[i]]
        -- update the current note with the current beat and get its old radius and type
        local oldRadius
        oldRadius = note:update(workingBeat, orbitRadius)

        local hitDistThreshold = (note.radius >= orbitRadius-hitForgiveness and note.radius < orbitRadius) or ((oldRadius < orbitRadius or note.radius <= orbitRadius+hitForgiveness) and note.radius >= orbitRadius)
        local holdDistThreshold = (oldRadius < orbitRadius+hitForgiveness or note.radius <= orbitRadius+hitForgiveness) and note.radius >= orbitRadius
        -- This makes notes always hit on the orbit exactly when in auto mode.
        if settings.autoMode then hitDistThreshold = holdDistThreshold end

        -- Check if note can be hit or is being hit
        if note.className == "SlideNote" then
            -- do default distance thresholding and scoring if a button was just pressed,
            -- otherwise score it like it's always perfect from the hold distance threshold
            if buttonPressed then
                if hitDistThreshold then
                    checkNoteHit(closestNotes[i], note, buttonPressed)
                end
            else
                if holdDistThreshold then
                    checkNoteHit(closestNotes[i], note, buttonHeld, true)
                end
            end
        else
            -- if not a slide note, score normally
            if hitDistThreshold then
                if settings.oneButtonMode then
                    if note.className == "ReleaseNote" then
                        checkNoteHit(closestNotes[i], note, buttonReleased)
                    else
                        checkNoteHit(closestNotes[i], note, buttonPressed)
                    end
                else
                    if note.className == "Note" then
                        checkNoteHit(closestNotes[i], note, hitPressed)
                    elseif note.className == "FlipNote" then
                        checkNoteHit(closestNotes[i], note, flipPressed)
                    elseif note.className == "ReleaseNote" then
                        checkNoteHit(closestNotes[i], note, buttonReleased)
                    end
                end
            end
        end
    end

    -- update the hold notes you're currently hitting
    for i = #hittingNotes, 1, -1 do
        local note = noteInstances[hittingNotes[i]]
        note:update(workingBeat, orbitRadius)

        updateLongNote(note, hittingNotes[i])
    end

    -- update the hold notes you could potentially catch
    for i = #catchableNotes, 1, -1 do
        local note = noteInstances[catchableNotes[i]]
        note:update(workingBeat, orbitRadius)

        checkNoteHit(catchableNotes[i], note, hitPressed)
    end

    -- kill everything in the death queue
    for i = #deathQueue, 1, -1 do
        killNote(deathQueue[i])
    end
end


local function createNotes()
    -- check if there's any notes left
    if #songTable.notes > 0 then
        -- get next note
        local nextNote = songTable.notes[1]
        
        -- check if it's time to add that note
        -- check if the note is spawned before the music starts or not
        if nextNote.spawnBeat < 0 then
            -- fake the currentBeat
            if nextNote.spawnBeat <= fakeCurrentBeat then
                -- Add note to instances
                spawnNote(nextNote.type, nextNote.spawnBeat, nextNote.hitBeat, nextNote.speed, nextNote.width, nextNote.position, nextNote.spin, nextNote.duration)
                -- Remove note from the table
                tableRemove(songTable.notes, 1)
                -- Call again to check for any other notes that need spawning
                createNotes()
            end

        elseif nextNote.spawnBeat <= currentBeat then
            -- Add note to instances
            spawnNote(nextNote.type, nextNote.spawnBeat, nextNote.hitBeat, nextNote.speed, nextNote.width, nextNote.position, nextNote.spin, nextNote.duration)
            -- Remove note from the table
            tableRemove(songTable.notes, 1)
            -- Call again to check for any other notes that need spawning
            createNotes()
        end
    end
end
--#endregion

local function updateEffects()
    -- update effects
    local fx = songTable.effects
    if fx ~= nil then
        -- update the screen inversion
        if fx.toggleInvert ~= nil then
            -- check if there's any more time the screen needs to be inverted
            if #fx.toggleInvert ~= 0 then
                -- get the next screen invert time
                local nextInversionTime = fx.toggleInvert[1]

                -- check if it's time for that inversion
                -- check if it's before the music
                if not music:isPlaying() then
                    if nextInversionTime <= fakeCurrentBeat then
                        -- toggle the screen inversion
                        invertedScreen = not invertedScreen
                        -- remove this inversion from the list
                        tableRemove(fx.toggleInvert, 1)
                    end
                else
                    if nextInversionTime <= currentBeat then
                        -- toggle the screen inversion
                        invertedScreen = not invertedScreen
                        -- remove this inversion from the list
                        tableRemove(fx.toggleInvert, 1)
                    end
                end
            end
        end

        -- update the orbit position
        -- update the orbit x
        if fx.moveOrbitX ~= nil then
            -- check if there's any more updates to the orbit's position
            if #fx.moveOrbitX ~= 0 then
                -- get the next movement time
                local nextMovementBeat = fx.moveOrbitX[1].beat
                -- get the next movement location
                local nextOrbitCenterX = fx.moveOrbitX[1].x

                -- calculate the current orbit x based on the animation style
                if fx.moveOrbitX[1].animation == "none" or fx.moveOrbitX[1].animation == nil then
                    -- if there's no animation, check if it's time to teleport into place
                    -- check if the music is playing
                    if not music:isPlaying() then
                        if fakeCurrentBeat >= nextMovementBeat then
                            orbitCenterX = nextOrbitCenterX
                            oldOrbitCenterX = orbitCenterX
                            lastMovementBeatX = nextMovementBeat
                            tableRemove(fx.moveOrbitX, 1)
                        end
                    else
                        if currentBeat >= nextMovementBeat then
                            orbitCenterX = nextOrbitCenterX
                            oldOrbitCenterX = orbitCenterX
                            lastMovementBeatX = nextMovementBeat
                            tableRemove(fx.moveOrbitX, 1)
                        end
                    end
                else
                    -- if there is animation, get our current time in the animation
                    local t = (currentBeat - lastMovementBeatX) / (nextMovementBeat - lastMovementBeatX)
                    if not music:isPlaying() then
                        t = (fakeCurrentBeat - lastMovementBeatX) / (nextMovementBeat - lastMovementBeatX)
                    end
                    t = mathMax(0, mathMin(1, t))

                    if fx.moveOrbitX[1].animation == "ease-in" then
                        orbitCenterX = oldOrbitCenterX+(nextOrbitCenterX-oldOrbitCenterX)*t^fx.moveOrbitX[1].power
                    elseif fx.moveOrbitX[1].animation == "ease-out" then
                        orbitCenterX = oldOrbitCenterX+(nextOrbitCenterX-oldOrbitCenterX)*t^(1/fx.moveOrbitX[1].power)
                    else
                        orbitCenterX = ease[fx.moveOrbitX[1].animation](t, oldOrbitCenterX, nextOrbitCenterX-oldOrbitCenterX, 1, fx.moveOrbitX[1].power)
                    end
                    -- set the old orbit x to the current one if we've reached the destination
                    if not music:isPlaying() then
                        if fakeCurrentBeat >= nextMovementBeat then
                            oldOrbitCenterX = orbitCenterX
                            lastMovementBeatX = nextMovementBeat
                            tableRemove(fx.moveOrbitX, 1)
                        end
                    else
                        if currentBeat >= nextMovementBeat then
                            oldOrbitCenterX = orbitCenterX
                            lastMovementBeatX = nextMovementBeat
                            tableRemove(fx.moveOrbitX, 1)
                        end
                    end
                end
            end
        else
            orbitCenterX = screenCenterX
        end
        -- update the orbit y
        if fx.moveOrbitY ~= nil then
            -- check if there's any more updates to the orbit's position
            if #fx.moveOrbitY ~= 0 then
                -- get the next movement time
                local nextMovementBeat = fx.moveOrbitY[1].beat
                -- get the next movement location
                local nextOrbitCenterY = fx.moveOrbitY[1].y

                -- calculate the current orbit x based on the animation style
                if fx.moveOrbitY[1].animation == "none" or fx.moveOrbitY[1].animation == nil then
                    -- if there's no animation, check if it's time to teleport into place
                    if not music:isPlaying() then
                        if fakeCurrentBeat >= nextMovementBeat then
                            orbitCenterY = nextOrbitCenterY
                            oldOrbitCenterY = orbitCenterY
                            lastMovementBeatY = nextMovementBeat
                            tableRemove(fx.moveOrbitY, 1)
                        end
                    else
                        if currentBeat >= nextMovementBeat then
                            orbitCenterY = nextOrbitCenterY
                            oldOrbitCenterY = orbitCenterY
                            lastMovementBeatY = nextMovementBeat
                            tableRemove(fx.moveOrbitY, 1)
                        end
                    end
                else
                    -- if there is animation, get our current time in the animation
                    local t = (currentBeat - lastMovementBeatY) / (nextMovementBeat - lastMovementBeatY)
                    if not music:isPlaying() then
                        t = (fakeCurrentBeat - lastMovementBeatY) / (nextMovementBeat - lastMovementBeatY)
                    end
                    t = mathMax(0, mathMin(1, t))

                    if fx.moveOrbitY[1].animation == "ease-in" then
                        orbitCenterY = oldOrbitCenterY+(nextOrbitCenterY-oldOrbitCenterY)*t^fx.moveOrbitY[1].power
                    elseif fx.moveOrbitY[1].animation == "ease-out" then
                        orbitCenterY = oldOrbitCenterY+(nextOrbitCenterY-oldOrbitCenterY)*t^(1/fx.moveOrbitY[1].power)
                    else
                        orbitCenterY = ease[fx.moveOrbitY[1].animation](t, oldOrbitCenterY, nextOrbitCenterY-oldOrbitCenterY, 1, fx.moveOrbitY[1].power)
                    end
                    -- set the old orbit x to the current one if we've reached the destination
                    if not music:isPlaying() then
                        if fakeCurrentBeat >= nextMovementBeat then
                            oldOrbitCenterY = orbitCenterY
                            lastMovementBeatY = nextMovementBeat
                            tableRemove(fx.moveOrbitY, 1)
                        end
                    else
                        if currentBeat >= nextMovementBeat then
                            oldOrbitCenterY = orbitCenterY
                            lastMovementBeatY = nextMovementBeat
                            tableRemove(fx.moveOrbitY, 1)
                        end
                    end
                end
            end
        else
            orbitCenterY = screenCenterY
        end

        -- update the text effects
        if fx.text ~= nil then
            -- check if there's any more text effects
            if #fx.text ~= 0 then
                -- add all current text effects to the instance list
                for i=#fx.text,1,-1 do
                    -- check if the music is playing yet
                    if music:isPlaying() then
                        if fx.text[i].startBeat <= currentBeat then
                            tableInsert(textInstances, fx.text[i])
                            tableRemove(fx.text, i)
                        end
                    else
                        if fx.text[i].startBeat <= fakeCurrentBeat then
                            tableInsert(textInstances, fx.text[i])
                            tableRemove(fx.text, i)
                        end
                    end
                end
            end
        end
        -- cull all text instances past their expiration
        for i=#textInstances,1,-1 do
            if music:isPlaying() then
                if textInstances[i].endBeat <= currentBeat then
                    tableRemove(textInstances, i)
                end
            else
                if textInstances[i].endBeat <= fakeCurrentBeat then
                    tableRemove(textInstances, i)
                end
            end
        end

        -- update the bpm
        if bpmChanges ~= nil then
            -- check if there's any more bpm changes
            if #bpmChanges ~= 0 then
                local nextBpmChange = bpmChanges[1]
                -- check if it's time for the next bpm change
                if nextBpmChange.beat <= currentBeat then
                    songBpm = nextBpmChange.bpm
                    tableRemove(bpmChanges, 1)
                    referenceTime = musicTime
                    referenceBeat = currentBeat + beatOffset
                end
            end
        end
    end
end

--#region Menu items
local function addToMenuMenuItem()
	return menu:addMenuItem("Exit Song", function()
		toMenu = true
		if restart then
			restart = false
		end
	end)
end

local function addRestartMenuItem()
	return menu:addMenuItem("Restart", function()
		restart = true
		if toMenu then
			toMenu = false
		end
	end)
end
--#endregion

--#region Mod handling
local mods <const> = {
    "oneButtonMode",
    "noCrankMode",
    "preciseMode",
    "autoMode",
    "damageMode",
    "speed",
}
local modDefaults <const> = {
    oneButtonMode = false,
    noCrankMode = false,
    preciseMode = false,
    autoMode = false,
    damageMode = "normal",
    speed = 1.0,
}
local storedMods = {}
local function storeMods()
    for i=#mods,1,-1 do
        local mod = mods[i]
        storedMods[mod] = settings[mod]
    end
end
local function resetMods()
    for i=#mods,1,-1 do
        local mod = mods[i]
        settings[mod] = modDefaults[mod]
    end
end
local function restoreMods()
    for i=#mods,1,-1 do
        local mod = mods[i]
        settings[mod] = storedMods[mod]
    end
end
--#endregion

--#endregion

--#region Global functions

local timeSinceStart
function updateSong()
    -- update the fake beat if the music isn't playing
    timeSinceStart = ((pd.sound.getCurrentTime()-startTime-3)*settings.speed) + settings.audioOffset*0.001
    fakeCurrentBeat = (timeSinceStart)*(songBpm/60)-beatOffset

    -- update the audio timer variable
    musicTime = music:getOffset() + settings.audioOffset*0.001
    -- update the current beat
    currentBeat = ((musicTime-referenceTime) / (60/songBpm))-beatOffset + referenceBeat

    -- check for failure
    if health <= 0 and (not tutorial or comboTutorial) and not disableDamage then
        failed = true
    end

    -- update how many notes are left
    notesLeft = #songTable.notes + #noteInstances

    -- check if the song is over
    songEnded = songTable.songEnd <= currentBeat or songEnded or failed

    -- if seconds since level loaded is 0, begin playing song
    if (timeSinceStart >= 0 and not music:isPlaying()) or songEnded then
        music:setRate(settings.speed)
        playMusic(music)
    end

    -- update fade in
    if fadeIn < 1 then fadeIn += 0.1 end

    -- Update the pulse if it's on a beat
    -- If it's before the music is playing, fake the pulses
    if not music:isPlaying() then
        if fakeCurrentBeat > lastBeat then
            pulse = pulseDepth
            lastBeat += 1
        else
            pulse = mathMax(pulse-1, 0)
        end
    else
        -- music is playing now, do real pulses
        if currentBeat > lastBeat then
            pulse = pulseDepth
            lastBeat += 1
        else
            pulse = mathMax(pulse-1, 0)
        end
    end
    
    -- update effects
    updateEffects()

    -- update cursor position based on crank position
    if not settings.noCrankMode then
        if cursorFlipped then
            cursorPos = crankPos+180
            if cursorPos > 360 then cursorPos -= 360 end
        else
            cursorPos = crankPos
        end

        -- update cursor x and y based on cursor position
        cursorX, cursorY = pointFromCircle(orbitCenterX, orbitCenterY, orbitRadius, cursorPos-90)
    end
    
    -- flip player if up is hit
    if flipPressed and not (settings.oneButtonMode or settings.noCrankMode) then flipCursor() end

	--update notes
	updateNotes()
    -- create new notes
    createNotes()


    -- check if they're restarting the song
    if restart then
        music:stop()
        setUpSong(restartTable.bpm, restartTable.bpmChanges, restartTable.beatOffset, restartTable.musicFilePath, restartTable.tablePath)
        restart = false
    end
    -- check if they are going back to the song select menu
    if toMenu then
        if fadeOut > 0 then
            fadeOut -= 0.1
        else
            music:stop()
            toMenu = false
            -- if playing a tutorial, go back to the tutorials
            if tutorial then
                tutorial = false
                comboTutorial = false
                menu:removeAllMenuItems()
                restoreMods() -- enable your selected mods again
                return "tutorialSelect"
            else
                return "songSelect"
            end
        end
    end
    -- check if the song is over and are going to the song end screen
    if songEnded then
        if tutorial then
            -- restart the 'song'
            music:stop()
            setUpSong(restartTable.bpm, restartTable.bpmChanges, restartTable.beatOffset, restartTable.musicFilePath, restartTable.tablePath)
            fadeIn = 1 -- disables the fade-in
            updateSong()
        else
            if fadeOut > 0 then
                fadeOut -= 0.1
            else
                menu:removeAllMenuItems()
                return "songEndScreen"
            end
        end
    end
    return "song"
end

local halfCombo
local healthBarDither <const> = {0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA}
function drawSong()
    invertedScreen = invertedScreen and not reduceFlashing

    halfCombo = (missedNotes == 0 and combo >= #songTable.notes and not settings.autoMode)
    if ((halfCombo and not invertedScreen) or (not halfCombo and invertedScreen)) and not tutorial then
        gfx.setImageDrawMode(gfx.kDrawModeInverted)
        gfx.clear(gfx.kColorBlack)
    end
    
    --draw background
    if not tutorial then
        if settings.drawBg then
            local bgW, bgH = bgAnim:image():getSize()
            local bgX = orbitCenterX-(bgW * 0.5)
            local bgY = orbitCenterY-(bgH * 0.5)
            bgAnim:draw(bgX, bgY)
        end


        --draw the point total
        if not settings.autoMode then gfx.drawText(score, 2, 2, fontFamilies.orbeatsSmall) end
        -- if hit text isn't centered, draw here
        if not settings.centerHitText then drawHitText(2, 13) end

    end

    if (not tutorial or comboTutorial) and not settings.autoMode then
        --draw the combo counter
        if combo >= minimumCombo then
            comboText:draw(2, 215)
            gfx.drawText(combo, 2+comboTextWidth+1, 215, fontFamilies.orbeatsSans)
        end
        
        --draw the health bar
        if not (disableDamage or noteDamage == maxHealth) then
            gfx.setColor(gfx.kColorBlack)
            gfx.setPattern(healthBarDither)
            gfx.setLineWidth(5)
            gfx.drawLine(0, screenHeight-3, screenWidth*(health*0.01), screenHeight-3)
        end
    end

    -- draw the tutorial exit text
    if tutorial then
        exitText:draw(screenWidth-exitTextW-3, 3)
    end

    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    --draw the orbit
    local orbitFrame
    if music:isPlaying() then
        orbitFrame = math.floor((currentBeat-math.floor(currentBeat)) * orbitAnim:getLength()) + 1
    else
        orbitFrame = math.floor((fakeCurrentBeat-math.floor(fakeCurrentBeat)) * orbitAnim:getLength()) + 1
    end
    if invertedScreen then gfx.setImageDrawMode(gfx.kDrawModeInverted) end
    orbitAnim:getImage(orbitFrame):drawCentered(orbitCenterX, orbitCenterY)

    local bgCol = gfx.kColorWhite
    local fgCol = gfx.kColorBlack
    if invertedScreen then
        gfx.setColor(gfx.kColorWhite)
        bgCol = gfx.kColorBlack
        fgCol = gfx.kColorWhite
    else
        gfx.setColor(gfx.kColorBlack)
    end
    
	--draw the notes
	for i = 1, #noteInstances do
        -- cap the visible notes
        if i > noteCap-notesKilled then
            break
        end
		-- get the current note
		local note = noteInstances[i]
		-- update the current note with the current level speed and get it's current radius, old radius, and position
        gfx.setColor(fgCol)
        note:draw(orbitCenterX, orbitCenterY, orbitRadius)
    end

    --draw the trail
    if flipTrail > 0 then
        gfx.setColor(fgCol)
        gfx.setDitherPattern(0.5)
        -- draw a circle where you were flipped to
        trailRadius = (flipTrail*invertedTrailLength)*cursorRadius
        gfx.fillCircleAtPoint(trailX, trailY, trailRadius)
        -- draw a triangle pointed where you flipped from
        pointX, pointY = pointFromCircle(trailX, trailY, -flipTrail, flipPos+90)
        gfx.fillTriangle(tangentStartX, tangentStartY, tangentEndX, tangentEndY, pointX, pointY)

        flipTrail = mathFloor(flipTrail/1.4)
    end 

    --draw and update the particles
    if missedNotes == 0 and combo >= #songTable.notes and not tutorial then
        if invertedScreen then
            gfx.setImageDrawMode(gfx.kDrawModeCopy)
        else
            gfx.setImageDrawMode(gfx.kDrawModeInverted)
        end
    end
    p:update()


    if invertedScreen then gfx.setImageDrawMode(gfx.kDrawModeInverted) else gfx.setImageDrawMode(gfx.kDrawModeCopy) end

	--draw the cursor
    if not settings.noCrankMode then
        local cursorImg = 1
        if buttonPressed then
            cursorImg = 2
        end
        if cursorFlipped then
            cursor:getImage(cursorImg):invertedImage():drawCentered(cursorX, cursorY)
        else
            cursor:getImage(cursorImg):drawCentered(cursorX, cursorY)
        end
    end

    --draw the centered hit text if enabled
    if settings.centerHitText or tutorial then drawHitText(hitTextX, hitTextY, bgCol) end

    -- draw text effects
    for i=#textInstances,1,-1 do
        if textInstances[i].font == nil then
            drawTextCentered(textInstances[i].text, textInstances[i].x, textInstances[i].y, fontFamilies.orbeatsSmall)
        else
            drawTextCentered(textInstances[i].text, textInstances[i].x, textInstances[i].y, fontFamilies[textInstances[i].font])
        end
    end

    -- draw the combo splash
    if settings.drawSplash and not tutorial then
        if splashTimer > 0 then
            if splashTimer < splashTime - 12 or splashTimer % 4 == 0 or splashTimer-1 % 4 == 0 then
                drawTextCentered(splashText, screenCenterX, screenCenterY, fontFamilies.carbonNumbers)
            end
            splashTimer -= 1
        end
    end


    gfx.setImageDrawMode(gfx.kDrawModeCopy)

    -- draw the fade out or in if fading out or in
    if fadeOut ~= 1 then
        gfx.setColor(gfx.kColorBlack)
        gfx.setDitherPattern(fadeOut)
        gfx.fillRect(0, 0, screenWidth, screenHeight)
    end
    if fadeIn ~= 1 then
        gfx.setColor(gfx.kColorWhite)
        gfx.setDitherPattern(fadeIn)
        gfx.fillRect(0, 0, screenWidth, screenHeight)
    end
end


function setUpSong(bpm, bpmChange, newBeatOffset, musicFilePath, tablePath)
    -- set song data vars
    songTable = json.decodeFile(pd.file.open(tablePath))
    songBpm = bpm
    if bpmChange ~= nil then
        for i=#bpmChange,1,-1 do
            bpmChanges[i] = bpmChange[i]
        end
    else bpmChanges = nil end
    beatOffset = newBeatOffset

    textInstances = {}


    restartTable.bpm = bpm
    restartTable.bpmChanges = bpmChanges
    restartTable.beatOffset = beatOffset
    restartTable.musicFilePath = musicFilePath
    restartTable.tablePath = tablePath

    -- load the music file
    music = pd.sound.fileplayer.new()
    music:load(musicFilePath)
    setMusicVolume(music,1)
    -- music:setFinishCallback(songOver())

    -- reset vars
    -- Note variables
    noteInstances = {}
    -- Song Variables
    score = 0
    perfectHits = 0
    hitNotes = 0
    missedNotes = 0
    notesLeft = #songTable.notes
    combo = 0
    largestCombo = 0
    splashText = 0
    splashTimer = 0
    fadeOut = 1
    fadeIn = 0
    songEnded = false
    health = maxHealth
    failed = false
    -- Music Variables
    lastBeat = -(songBpm/60)*3
    referenceTime = 0
    referenceBeat = 0
    startTime = pd.sound.getCurrentTime()
    -- Misc variables
    invertedScreen = false
    cursorFlipped = false
    orbitCenterX = screenCenterX
    orbitCenterY = screenCenterY
    oldOrbitCenterX = orbitCenterX
    oldOrbitCenterY = orbitCenterY
    lastMovementBeatX = lastBeat
    lastMovementBeatY = lastMovementBeatX
    lastNoteChecked = -8

    -- Disable mods for the tutorials
    if tutorial then
        storeMods()
        resetMods()
    end
end

function setScoreMult(mult)
    currentMaxPoints = math.floor(maxNoteScore*mult)
end

function updateDamage()
    disableHeal, disableDamage = false, false
    noteDamage = maxHealth*0.2
    if settings.damageMode == "normal" then return end

    if settings.damageMode == "no fail" then
        disableDamage = true
        return
    end

    disableHeal = true
    if settings.damageMode == "no heal" then return end
    
    -- no miss is chosen
    noteDamage = maxHealth
end

function setGameMenuItems(isTutorial)
    -- reset system menu items
    menu:removeAllMenuItems()
    -- add 'to menu' item
    addToMenuMenuItem()
    -- add restart item if not a tutorial
    if not (isTutorial ~= nil and isTutorial) then addRestartMenuItem() end
end

--#endregion