
-- Define constants
local pd <const> = playdate
local gfx <const> = pd.graphics
local tmr <const> = pd.timer

local floor <const> = math.floor
local ceil <const> = math.ceil
local abs <const> = math.abs
local sin <const> = math.sin
local cos <const> = math.cos
local rad <const> = math.rad
local max <const> = math.max
local min <const> = math.min


--#region Math and Numbers

--#region Circles and Ellipses
local radians
--- Takes a circle and a number of degrees and returns
--- coordinates corrosponding to the point at `degrees`
--- around its circumference.
--- 
--- The rightmost side is 0°/360°, and degrees go clockwise.
---@param circleX number
---@param circleY number
---@param radius number
---@param degrees number
---@return number x
---@return number y
function pointFromCircle(circleX, circleY, radius, degrees)
    radians = rad(degrees)
    return circleX + radius * cos(radians), circleY + radius * sin(radians)
end

--- Takes an ellipse and a number of degrees and returns
--- coordinates corrosponding to the point at `degrees`
--- around its circumference.
--- 
--- The rightmost side is 0°/360°, and degrees go clockwise.
---@param ellipseX number
---@param ellipseY number
---@param xRadius number
---@param yRadius number
---@param degrees number
---@return number x
---@return number y
function pointFromEllipse(ellipseX, ellipseY, xRadius, yRadius, degrees)
    radians = rad(degrees)
    return ellipseX + xRadius * cos(radians), ellipseY + yRadius * sin(radians)
end

local cphi, sphi, crad, srad, xdiam, ydiam
--- Takes a rotated ellipse and a number of degrees and
--- returns coordinates corrosponding to the point at
--- `degrees` around its circumference.
--- 
--- `ellipsePhi` is the rotation of the ellipse itself
--- in radians.
--- 
--- If `skipRad` is true, `degrees` will instead be
--- assumed to be radians.
--- 
--- The right point of the ellipse is 0°/360°, and
--- degrees go clockwise.
---@param ellipseX number
---@param ellipseY number
---@param xRadius number
---@param yRadius number
---@param ellipsePhi number
---@param degrees number
---@param skipRad? boolean
---@return number x
---@return number y
function pointFromRotatedEllipse(ellipseX, ellipseY, xRadius, yRadius, ellipsePhi, degrees, skipRad)
    radians = degrees
    if not skipRad then radians = rad(degrees) end
    crad, srad = cos(radians), sin(radians)
    cphi, sphi = cos(ellipsePhi), sin(ellipsePhi)
    xdiam, ydiam = xRadius*2, yRadius*2
    return  ellipseX + xdiam * crad * cphi - ydiam * srad * sphi,
            ellipseY + xdiam * crad * sphi + ydiam * srad * cphi
end

--- Returns the ctheta, stheta, and theta for a given arc
--- length and number of steps. Length is assumed to be in
--- degrees unless skipRad is true.
--- 
--- **ctheta and stheta should be stored and reused
--- instead of calculated every frame.**
---@param steps integer
---@param length number
---@param skipRad? boolean
---@return number ctheta
---@return number stheta
---@return number theta
function getThetas(steps, length, skipRad)
    local t = length
    if not skipRad then t = rad(length) end
    local st = t/steps
    return cos(st), sin(st), t
end

local x1, y1 -- the last step's point
local dx, dy -- The distance from the centerpoint
local x2, y2 -- The distances of the current step's point from the centerpoint
--- An optimized function for calling a function at each
--- step along an arc.
--- 
--- `cx`, `cy` is the centerpoint of the ellipse.
--- 
--- `px`, `py` is the starting position of the arc. This also defines the radius
--- of the ellipse. Steps are made clockwise from here.
--- 
--- `steps` is the number of steps from the start to the end of the arc.
--- 
--- `ctheta` and stheta are precalculated values that should be obtained from
--- `getThetas`, and should **not** be calculated every frame if possible.
--- 
--- `stepCallback` is the function to call at each step. Four numberic arguments
--- are passed into the callback that define the position of the current step
--- and the position of the last step.
--- 
--- Returns the position of the end of the arc.
---@param cx number
---@param cy number
---@param px number
---@param py number
---@param steps integer
---@param ctheta number
---@param stheta number
---@param stepCallback function
---@return number endX
---@return number endY
function stepAcrossArc(cx, cy, px, py, steps, ctheta, stheta, stepCallback)
    x1, y1 = px, py
    dx, dy = x1 - cx, y1 - cy
    for i=steps,1,-1 do
        x2 = ctheta*dx - stheta*dy
        y2 = stheta*dx + ctheta*dy
        stepCallback(x2+cx, y2+cy, x1, y1, i) -- provides the current step's point, then the last step's point, then the current step index
        dx = x2
        dy = y2
        x1 = x2+cx
        y1 = y2+cy
    end
    return x1, y1 --return the arc end's position
end

local s_xy, s_yx -- aspect ratio-scaled stheta values
--- An optimized function for calling a function at each
--- step along an arc of an ellipse.
--- 
--- `cx`, `cy` is the centerpoint of the ellipse.
--- 
--- `px`, `py` is the starting position of the arc. This also defines the radius
--- of the ellipse. Steps are made clockwise from here.
--- 
--- `rx` and `ry` are the x and y radii of the ellipse. *Note that this function does
--- not allow for rotated ellipses.*
--- 
--- `steps` is the number of steps from the start to the end of the arc.
--- 
--- `ctheta` and stheta are precalculated values that should be obtained from
--- `getThetas`, and should **not** be calculated every frame if possible.
--- 
--- `stepCallback` is the function to call at each step. Four numberic arguments
--- are passed into the callback that define the position of the current step
--- and the position of the last step.
--- 
--- Returns the position of the end of the arc.
---@param cx number
---@param cy number
---@param px number
---@param py number
---@param rx number
---@param ry number
---@param steps integer
---@param ctheta number
---@param stheta number
---@param stepCallback function
---@return number endX
---@return number endY
function stepAcrossEllipseArc(cx, cy, px, py, rx, ry, steps, ctheta, stheta, stepCallback)
    x1, y1 = px, py
    dx, dy = x1 - cx, y1 - cy
    s_xy = (rx/ry)*stheta
    s_yx = (ry/rx)*stheta
    for i=steps,1,-1 do
        x2 = ctheta*dx - s_xy*dy
        y2 = s_yx*dx + ctheta*dy
        stepCallback(x2+cx, y2+cy, x1, y1, i) -- provides the current step's point, then the last step's point, then the current step index
        dx = x2
        dy = y2
        x1 = x2+cx
        y1 = y2+cy
    end
    return x1, y1 --return the arc end's position
end

--- An optimized function for calling a function at each
--- counter-clockwise step along an arc.
--- 
--- `cx`, `cy` is the centerpoint of the ellipse.
--- 
--- `px`, `py` is the starting position of the arc. This also defines the radius
--- of the ellipse. Steps are made clockwise from here.
--- 
--- `steps` is the number of steps from the start to the end of the arc.
--- 
--- `ctheta` and stheta are precalculated values that should be obtained from
--- `getThetas`, and should **not** be calculated every frame if possible.
--- 
--- `stepCallback` is the function to call at each step. Four numberic arguments
--- are passed into the callback that define the position of the current step
--- and the position of the last step.
--- 
--- Returns the position of the end of the arc.
---@param cx number
---@param cy number
---@param px number
---@param py number
---@param steps integer
---@param ctheta number
---@param stheta number
---@param stepCallback function
---@return number endX
---@return number endY
function stepAcrossArcCCW(cx, cy, px, py, steps, ctheta, stheta, stepCallback)
    x1, y1 = px, py
    dx, dy = x1 - cx, y1 - cy
    for i=steps,1,-1 do
        x2 = ctheta*dx + stheta*dy
        y2 = ctheta*dy - stheta*dx
        stepCallback(x2+cx, y2+cy, x1, y1, i) -- provides the current step's point, then the last step's point, then the current step index
        dx = x2
        dy = y2
        x1 = x2+cx
        y1 = y2+cy
    end
    return x1, y1 --return the arc end's position
end

--- An optimized function for calling a function at each
--- counter-clockwise step along an arc of an ellipse.
--- 
--- `cx`, `cy` is the centerpoint of the ellipse.
--- 
--- `px`, `py` is the starting position of the arc. This also defines the radius
--- of the ellipse. Steps are made clockwise from here.
--- 
--- `rx` and `ry` are the x and y radii of the ellipse. *Note that this function does
--- not allow for rotated ellipses.*
--- 
--- `steps` is the number of steps from the start to the end of the arc.
--- 
--- `ctheta` and stheta are precalculated values that should be obtained from
--- `getThetas`, and should **not** be calculated every frame if possible.
--- 
--- `stepCallback` is the function to call at each step. Four numberic arguments
--- are passed into the callback that define the position of the current step
--- and the position of the last step.
--- 
--- Returns the position of the end of the arc.
---@param cx number
---@param cy number
---@param px number
---@param py number
---@param rx number
---@param ry number
---@param steps integer
---@param ctheta number
---@param stheta number
---@param stepCallback function
---@return number endX
---@return number endY
function stepAcrossEllipseArcCCW(cx, cy, px, py, rx, ry, steps, ctheta, stheta, stepCallback)
    x1, y1 = px, py
    dx, dy = x1 - cx, y1 - cy
    s_xy = (rx/ry)*stheta
    s_yx = (ry/rx)*stheta
    for i=steps,1,-1 do
        x2 = ctheta*dx + s_xy*dy
        y2 = ctheta*dy - s_yx*dx
        stepCallback(x2+cx, y2+cy, x1, y1, i) -- provides the current step's point, then the last step's point, then the current step index
        dx = x2
        dy = y2
        x1 = x2+cx
        y1 = y2+cy
    end
    return x1, y1 --return the arc end's position
end
--#endregion


--- Returns a number between currentVal and targetVal. Speed
--- determines which the returned value is closer to, with 0
--- returning currentVal and 1 returning targetVal.
---@param currentVal number
---@param targetVal number
---@param speed number
---@return number
function closeDistance(currentVal, targetVal, speed)
    if currentVal ~= targetVal then
        return currentVal + (targetVal - currentVal)*speed
    end
    return currentVal
end

--- Returns -1, 0, or 1 according to the sign of the given
--- number.
---@param number number
---@return integer
function sign(number)
    return number > 0 and 1 or (number == 0 and 0 or -1)
end

--- Truncates a number to the specified power of ten.
---
--- A power of 1 is equivalent to `math.floor`. A power of
--- 0.1 truncates to the tenth, and 0.01 truncates to the
--- hundreth.
--- 
--- Power default to 0.01.
---@param number number
---@param power number
---@return number
function trunc(number, power)
    if sign(number) == 0 then return number end

    if power == nil then power = 0.01 end
    local iPower = 1/power

    if sign(number) > 0 then
        return floor(number*iPower)*power
    end

    return ceil(number*iPower)*power
end

--- Clamps `x` between `mn` and `mx`.
---@param x number
---@param mn number
---@param mx number
---@return number
function clamp(x, mn, mx)
    return max(mn, min(mx, x))
end

--- Returns the nearest integer.
---@param number number
---@return integer
function round(number)
    local integralPart = floor(number)
    local fractionalPart = number - integralPart

    if fractionalPart == 0.5 then
        -- Check if the integral part is even
        if integralPart % 2 == 0 then
            return integralPart  -- Round to the nearest even number
        else
            return integralPart+1  -- Round up for odd integral part
        end
    else
        return floor(number + 0.5)  -- Round normally for other cases
    end
end

--- Used to snap any point to every other x/y.
--- 
--- This is useful for making sure that images
--- with dithering don't flicker.
---@param x number
---@param y number
---@return integer x2
---@return integer y2
function pointToTwos(x, y)
    return round(x*0.5)*2, round(y*0.5)*2
end

--#endregion

--#region Strings and Text

--#region Symbols and Strings
oops = oops

char = {}
char.A = "Ⓐ"
char.B = "Ⓑ"
char.a = "Ⓐ"
char.b = "Ⓑ"
char.left = "←"
char.up = "↑"
char.right = "→"
char.down = "↓"
char.dir = "✛"
char.menu = "⊙"
char.cw = "↻"
char.ccw = "↺"
char.div = "∘--∘"

inputText = {
    left = char.left.."/"..char.ccw,
    right = char.right.."/"..char.cw,
    confirm = "Confirm:"..char.up.."/"..char.A,
    back = "Back:"..char.down.."/"..char.B,
    select = "Select:"..char.left.."/"..char.right.."/"..char.A,
    save = "Save and Exit:"..char.B,
    scroll = "Scroll:"..char.down.."/"..char.cw.."/"..char.up.."/"..char.ccw
}
--#endregion

--#region Fonts and Font Families
fontFamilies = {}
fontFamilies.orbeatsSans = gfx.font.newFamily({
    [gfx.font.kVariantNormal] = "fonts/Orbeats Sans"
})
fontFamilies.orbeatsSmall = gfx.font.newFamily({
    [gfx.font.kVariantNormal] = "fonts/Orbeats Small"
})
fontFamilies.odinRounded = gfx.font.newFamily({
    [gfx.font.kVariantNormal] = "fonts/Odin Rounded PD"
})
fontFamilies.carbonNumbers = gfx.font.newFamily({
    [gfx.font.kVariantNormal] = "fonts/Carbon Numbers"
})
fontFamilies.sinCos = gfx.font.newFamily({
    [gfx.font.kVariantNormal] = "fonts/sin.cos"
})

fonts = {}
fonts.orbeatsSans = gfx.font.new("fonts/Orbeats Sans")
fonts.orbeatsSmall = gfx.font.new("fonts/Orbeats Small")
fonts.odinRounded = gfx.font.new("fonts/Odin Rounded PD")
fonts.carbonNumbers = gfx.font.new("fonts/Carbon Numbers")
fonts.sinCos = gfx.font.new("fonts/sin.cos")
--#endregion

function commaFormat(number)
    return string.format("%d", number):reverse():gsub( "(%d%d%d)" , "%1," ):reverse():gsub("^,","")
end

--#endregion

--#region Images and Drawing

notePatterns = {
    {0x99, 0x66, 0x66, 0x99, 0x99, 0x66, 0x66, 0x99}, -- checker big
    {0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA}, -- checker
    {0xD2, 0x5A, 0x4B, 0x69, 0x2D, 0xA5, 0xB4, 0x96}, -- diagonal
    {0x83, 0x7C, 0x45, 0x55, 0x45, 0x7C, 0x83, 0xBB}, -- squares and rectangles
    {0x5A, 0xA5, 0x5A, 0xA5, 0xA5, 0x5A, 0xA5, 0x5A}, -- circles
    {0x77, 0x11, 0xDD, 0x44, 0x77, 0x11, 0xDD, 0x44}, -- zigzags
    {0xF3, 0xF3, 0x30, 0x30, 0x3F, 0x3F, 0x3, 0x3}, -- big zigzags
    {0xA6, 0x59, 0x65, 0x9A, 0x6A, 0x95, 0x56, 0xA9} -- sharp zigzags
}

bgImage = gfx.image.new("sprites/stars2")
pointerImage = gfx.image.new("sprites/pointer")

animationTime = 300

function drawTextCentered(text, x, y, fontFamily)
    -- draws text centered both horizontally and vertically to the point given
    local textWidth, textHeight = gfx.getTextSize(text, fontFamily)
    gfx.setFontFamily(fontFamily)
    gfx.drawTextAligned(text, x, y-textHeight*0.5, kTextAlignment.center)
end


local imageCache = {}
function getImage(path, mapNum)
    if imageCache[path] == nil then
        if pd.file.exists(path) then
            imageCache[path] = gfx.image.new(path)
        else
            -- check if we're caching a difficulty map icon
            if mapNum == nil then
                imageCache[path] = gfx.image.new("sprites/missingArt")
            else
                -- if true, give it the correct icons
                imageCache[path] = gfx.image.new("sprites/missingMap"..(mapNum%5))
            end
        end
    end
    return imageCache[path]
end

--#endregion

--#region Audio

--#region SFX
sfx = {}
sfx.low = pd.sound.sampleplayer.new("sfx/low")
sfx.mid = pd.sound.sampleplayer.new("sfx/mid")
sfx.high = pd.sound.sampleplayer.new("sfx/high")
sfx.play = pd.sound.sampleplayer.new("sfx/play")
sfx.click = pd.sound.sampleplayer.new("sfx/click")
sfx.switch = pd.sound.sampleplayer.new("sfx/switch")
sfx.tap = pd.sound.sampleplayer.new("sfx/tap")
sfx.jingle = pd.sound.sampleplayer.new("sfx/jingle")
-- sfx.combo_break = pd.sound.sampleplayer.new("sfx/combo_break")
local function getListOfHitSfx()
    local sfxFiles = pd.file.listFiles("/sfx/hit/")
    if sfxFiles == nil then sfxFiles = {} end

    for i=#sfxFiles,1,-1 do
        if sfxFiles[i]:sub(-4) ~= '.pda' then
            tableRemove(sfxFiles, i)
        else
            sfxFiles[i] = sfxFiles[i]:sub(1, -5)
            print(sfxFiles[i])
        end
    end

    local hitSfx = {}
    for i=1,#sfxFiles do
        hitSfx[i] = pd.sound.sampleplayer.new("sfx/hit/"..sfxFiles[i])
    end

    return hitSfx
end
sfx.hit = getListOfHitSfx()

--- Plays a sound through the global sfx volume handler.
---@param samplePlayerAudio _SamplePlayer
function playSound(samplePlayerAudio)
    samplePlayerAudio:setVolume(settings.sfxVolume)
    samplePlayerAudio:play()
end
--#endregion

--#region Music

--- Plays music through the global music volume handler.
---@param filePlayerAudio _FilePlayer
---@param repeatCount? integer
function playMusic(filePlayerAudio, repeatCount)
    filePlayerAudio:setVolume(settings.musicVolume)
    if repeatCount ~= nil then
        filePlayerAudio:play(repeatCount)
    else
        filePlayerAudio:play()
    end
end

--- Sets music volume through the global music volume handler.
---@param filePlayerAudio _FilePlayer
---@param volume number
---@param ... any
function setMusicVolume(filePlayerAudio, volume, ...)
    filePlayerAudio:setVolume(volume*settings.musicVolume, volume*settings.musicVolume, ...)
end

--- Returns the proper volume of music being handled by the
--- global music volume handler.
--- 
--- Music played with `playMusic` will not return the
--- correct volume if the volume is gotten with the
--- `getVolume` method.
---@param filePlayerAudio _FilePlayer
---@return unknown
function getMusicVolume(filePlayerAudio)
    return filePlayerAudio:getVolume()/settings.musicVolume
end

bgmIntro = pd.sound.fileplayer.new("bgm/intro")
menuBgm = pd.sound.fileplayer.new("bgm/we are all listening")

---@return boolean
function isMenuMusicPlaying()
    return bgmIntro:isPlaying() or menuBgm:isPlaying()
end

function playMenuMusic()
    if isMenuMusicPlaying() then return end

    playMusic(bgmIntro, 1)
    bgmIntro:setFinishCallback(function()
        menuBgm:setOffset(6.741)
        playMusic(menuBgm, 0)
        setMusicVolume(menuBgm, getMusicVolume(bgmIntro))
    end)
    setMusicVolume(bgmIntro, 1)
end

function stopMenuMusic()
    if not isMenuMusicPlaying() then return end
    bgmIntro:setFinishCallback(function ()
        return
    end)
    bgmIntro:stop()
    menuBgm:stop()
end

function setMenuMusicVolume(volume, fade)
    if not isMenuMusicPlaying() then return end

    if fade == nil then fade = 0 end

    if bgmIntro:isPlaying() then
        setMusicVolume(bgmIntro, volume, fade)
    elseif menuBgm:isPlaying() then
        setMusicVolume(menuBgm, volume, fade)
    end
end

--#endregion

--#endregion

--#region Input Handling

crankPos = 0
crankChange = 0
upPressed = false
downPressed = false
leftPressed = false
rightPressed = false
aPressed = false
bPressed = false
hitPressed = false
flipPressed = false
buttonPressed = false
upHeld = false
downHeld = false
leftHeld = false
rightHeld = false
aHeld = false
bHeld = false
buttonHeld = false
buttonReleased = false

function updateInputs()
    -- update crank position
    crankPos = pd.getCrankPosition()
    crankChange = pd.getCrankChange()
    stats.crankTurns += abs(crankChange)/360
    -- update button inputs
    upPressed = pd.buttonJustPressed(pd.kButtonUp)
    downPressed = pd.buttonJustPressed(pd.kButtonDown)
    leftPressed = pd.buttonJustPressed(pd.kButtonLeft)
    rightPressed = pd.buttonJustPressed(pd.kButtonRight)
    aPressed = pd.buttonJustPressed(pd.kButtonA)
    bPressed = pd.buttonJustPressed(pd.kButtonB)

    hitPressed = downPressed or bPressed or rightPressed
    flipPressed = upPressed or aPressed or leftPressed
    buttonPressed = hitPressed or flipPressed

    upHeld = pd.buttonIsPressed(pd.kButtonUp)
    downHeld = pd.buttonIsPressed(pd.kButtonDown)
    leftHeld = pd.buttonIsPressed(pd.kButtonLeft)
    rightHeld = pd.buttonIsPressed(pd.kButtonRight)
    aHeld = pd.buttonIsPressed(pd.kButtonA)
    bHeld = pd.buttonIsPressed(pd.kButtonB)

    buttonHeld = downHeld or bHeld or upHeld or aHeld or leftHeld or rightHeld

    buttonReleased = pd.buttonJustReleased(pd.kButtonUp) or
                     pd.buttonJustReleased(pd.kButtonDown) or
                     pd.buttonJustReleased(pd.kButtonLeft) or
                     pd.buttonJustReleased(pd.kButtonRight) or
                     pd.buttonJustReleased(pd.kButtonA) or
                     pd.buttonJustReleased(pd.kButtonB)
end

--#endregion

--#region Record Handling

stats = pd.datastore.read("stats")
if stats == nil then
    stats = {}
end

--- Sets any table-bound statistic to the supplied value if not already set.
--- 
--- Value defaults to 0.
--- Table defaults to `stats`.
---@param stat string
---@param value? any
---@param table? table
---@return any
function initStat(stat, value, table)
    if value == nil then value = 0 end
    if table == nil then table = stats end
    if table[stat] == nil then
        table[stat] = value
        return value
    else
        return table[stat]
    end
end

--- Increments a numeric table-bound statistic by the supplied value.
--- If not already defined, the stat is defined as the value.
--- 
--- Value defaults to 1.
--- Table defaults to `stats`.
---@param stat string
---@param value? number
---@param table? table
---@return nil
function incrementStat(stat, value, table)
    if value == nil then value = 1 end
    if table == nil then table = stats end
    if table[stat] ~= nil then
        table[stat] += value
    else
        table[stat] = value
    end
    return table[stat]
end

scores = pd.datastore.read("scores")
if scores == nil then
    scores = {}
end

---@param songName string
---@param difficulty string
---@return integer score
---@return integer combo
---@return string rank
---@return boolean fullCombo
---@return boolean allPerfect
function getMapRecords(songName, difficulty)

    if scores[songName] == nil then scores[songName] = {} end

    if scores[songName][difficulty] == nil then scores[songName][difficulty] = {} end

    local hiScore = initStat("score", 0, scores[songName][difficulty])
    local hiCombo = initStat("combo", 0, scores[songName][difficulty])
    local rating = initStat("rating", "-", scores[songName][difficulty])
    local fullCombo = initStat("fc", false, scores[songName][difficulty])
    local allPerfect = initStat("ap", false, scores[songName][difficulty])

    return hiScore, hiCombo, rating, fullCombo, allPerfect
end

--#endregion

function replaceTimer(timer, ...)
    timer:pause()
    timer:remove()
    return tmr.new(...)
end