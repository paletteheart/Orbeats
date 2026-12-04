
local pd <const> = playdate
local gfx <const> = pd.graphics
local tmr <const> = pd.timer

local screenHeight <const> = 240
local screenWidth <const> = 400

local width <const> = 250
local slope <const> = 12

local run <const> = screenHeight/slope
local x1 <const> = (-width-run)*0.5
local x2 <const> = x1+width
local x3 <const> = (width+run)*0.5 -- doubles as half of the total width of the polygon
local x4 <const> = x3-width
local startVal <const> = screenWidth+x3*3
local endVal <const> = -x3

class('Sheen', {timer = tmr.new(0, startVal, startVal)}).extends(Object)

function Sheen:start()
    self.timer = tmr.new(20000, startVal, endVal)
    self.timer.repeats = true
end

function Sheen:stop()
    self.timer:remove()
end

function Sheen:draw()
    gfx.setColor(gfx.kColorWhite)
    gfx.setDitherPattern(0.5)
    -- draws a parallelogram with a height of the screen and top/bottom
    -- face width of `width`, with the slope of the right/left faces
    -- defined by `slope`. It's horz. centered around the timer value.
    gfx.fillPolygon(self.timer.value+x1, screenHeight, self.timer.value+x2, screenHeight, self.timer.value+x3, 0, self.timer.value+x4, 0)
end