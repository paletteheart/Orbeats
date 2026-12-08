
local pd <const> = playdate
local gfx <const> = pd.graphics
local tmr <const> = pd.timer

local screenWidth <const>, screenHeight <const> = 400, 240
local screenCenterX <const>, screenCenterY <const> = screenWidth/2, screenHeight/2

class("TextMarquee", {timer = tmr.new(0)}).extends()

function TextMarquee:createMarqueeImage(str, font)
    return gfx.imageWithText(tostring(str), screenWidth*2, self.height, gfx.kColorClear, nil, oops, kTextAlignment.left, font)
end

function TextMarquee:setState(state)
    if self.state == state then return end
    self.state = state
    self.textWidth, _height = self.states[self.state]:getSize()
    self.timerLength = self.duration*(self.textWidth/screenWidth)
    self.textNum = math.ceil(screenWidth/self.textWidth)+1
    if self.timer.timeLeft > 0 then
        self:stop()
        self:start()
    end
end

--- `stateTable` is a table of key-value pairs, where each key is
--- a state that the marquee can be in, and each value is the
--- string that will be scrolling across the marquee when in that
--- state. *Included strings will not be dynamic.*
--- 
--- `font` is the font that will be used for the text shown in
--- the marquee.
--- 
--- `duration` is how long it will take for the marquee to scroll
--- text from one edge of the screen to the opposite edge in
--- milliseconds. *Defaults to 20,000.*
--- 
---@param stateTable table
---@param font playdate.graphics.font
---@param duration? number
function TextMarquee:init(stateTable, font, duration)
    self.height = font:getHeight()
    self.textWidth, self.timerLength, self.textNum, self.state = 0, 0, 0, nil -- init
    self.states = {}
    for k,v in pairs(stateTable) do
        self.states[k] = self:createMarqueeImage(v, font)
    end

    self.beforeDrawFunc = function (textWidth, height)
        return
    end
    self.y = 0
    self.duration = 20000
    if duration ~= nil then self.duration = duration end
end

function TextMarquee:start()
    self.timer = tmr.new(self.timerLength, 0, self.textWidth)
    self.timer.repeats = true
end

function TextMarquee:stop()
    self.timer:remove()
end

function TextMarquee:draw(y)

    if y ~= nil then self.y = y end

    self.beforeDrawFunc(self.textWidth, self.height)

    for i=1,self.textNum do
        self.states[self.state]:draw(-self.timer.value+self.textWidth*(i-1), self.y)
    end
end