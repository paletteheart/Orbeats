
local pd <const> = playdate
local gfx <const> = pd.graphics

local abs <const> = math.abs
local min <const> = math.min
local max <const> = math.max


class('RotarySelector').extends(Object)

--#region Variable Handling Methods
function RotarySelector:getItemArcLength()
    if self.itemDrawDist ~= nil then
        return self.itemSpacing*(self.itemDrawDist*2+1)
    end

    return 360
end

function RotarySelector:updateThetas()
    local steps = self.itemNumber
    if self.itemDrawDist ~= nil then steps = self.itemDrawDist*2+1 end
    self.ctheta, self.stheta = getThetas(steps, self:getItemArcLength())
end

function RotarySelector:updateAutoSpacing()
    if self.autoSpace then
        self.itemSpacing = 360/self.itemNumber
    end
end

function RotarySelector:toggleAutoSpacing(enable)
    if enable == nil then
        self.autoSpace = not self.autoSpace
    else
        self.autoSpace = enable
    end
    self:updateAutoSpacing()
    self:updateThetas()
end

function RotarySelector:setItemSpacing(number)
    if self.autoSpace then self:toggleAutoSpacing(false) end
    self.itemSpacing = number
    self:updateThetas()
end

function RotarySelector:setItemNumber(number)
    self.itemNumber = number
    if self.selectionRounded > self.itemNumber then self.selectionRounded = self.itemNumber end
    if self.autoSpace then self:updateAutoSpacing() end
    self:updateThetas()
end

function RotarySelector:setSelection(number)
    self.selection = number
    self.selectionRounded = clamp(round(self.selection), 1, self.itemNumber)
    self.oldSelection = self.selectionRounded
end

function RotarySelector:getItemPos(index)
    if index < 1 or index > self.itemNumber then return nil end

    return -(self.selection-index)*self.itemSpacing+self.selectionDir
end

function RotarySelector:toggleClockwise(enable)
    if enable == nil then
        self.clockwise = not self.clockwise
    else
        self.clockwise = enable
    end
    if self.clockwise then self.dirMult = 1 else self.dirMult = -1 end
end
--#endregion


--#region Selector Handling Methods
function RotarySelector:init(itemNumber)
    self.selection = 1
    self.selectionRounded = 1
    self.oldSelection = 1
    self:setItemNumber(itemNumber)
    self.crankSensitivity = 1/30 -- number between 0 and 1 that determines how sensitive it is to crank movement
    self.loops = true -- to loop the selection if you continue past the first/last item
    self.quickNav = false -- if true, allows you to hold left/right to quickly go through items
    self.active = true -- if false, will not update based on inputs
    self.selectionChangeFunc = function () sfx.switch:play() end -- is called when the rounded selection changes
    
    self.yRadius = nil
    self.radius = 100
    self.x = 0
    self.y = 0
    self.selectionDir = -90 -- where the selected item should be on the ellipse
    self.clockwise = true -- whether to draw the items clockwise or not
    self.dirMult = 1 -- should be 1 if clockwise, -1 if not
    self.itemSpacing = 45 -- the number of degrees between each item if not auto spaced
    self.autoSpace = false -- if true spaces items an equal distance from each other around the ellipse
    self.itemDrawDist = 3 -- if set to an integer, will only draw items up to that number away from the current selection
    self.beforeDrawFunc = function () return end -- is called before drawing any items, good for setting variables or graphics settings before drawing
    self.itemDrawFunc = function (i, x, y) return end -- will have the item's x and y passed as arguments
    self.hide = false -- if true will draw nothing

    self:updateThetas()
end

local leftHeldFor, rightHeldFor = 0, 0
function RotarySelector:update()
    -- if active, respond to input
    if self.active then
        -- update how long left and right has been held
        if self.quickNav then
            if leftHeld then
                leftHeldFor += 1
            else
                leftHeldFor = 0
            end
            if rightHeld then
                rightHeldFor += 1
            else
                rightHeldFor = 0
            end
        end
        
        -- update the selection based on cranking and left/right presses
        if leftPressed or leftHeldFor > 15 then
            self.selection = round(self.selection)-0.51*self.dirMult
        end
        if rightPressed or rightHeldFor > 15 then
            self.selection = round(self.selection)+0.51*self.dirMult
        end
        self.selection += crankChange*self.crankSensitivity*self.dirMult
    end

    -- loop selection
    if self.loops then
        if self.selection > self.itemNumber+0.5 then
            self.selection -= self.itemNumber
        elseif self.selection < 0.5 then
            self.selection += self.itemNumber
        end
    end

    -- round the selection
    self.selectionRounded = clamp(round(self.selection), 1, self.itemNumber)

    -- move the selection to the nearest integer if not moving the crank or if past the edge of the list
    if (abs(crankChange) < 0.1 or not self.active) or self.selection > self.itemNumber or self.selection < 1 then
        self.selection = closeDistance(self.selection, self.selectionRounded, 0.3)
    end

    -- check if the selection has changed
    if self.selectionRounded ~= self.oldSelection then
        self.selectionChangeFunc()
        self.oldSelection = self.selectionRounded
    end
end

local steps, offset
local startX, startY, startPos
local isCircle = true
local index
---Draws the rotary selector. Will set any passed values.
---@param x? number
---@param y? number
---@param radius? number
---@param yRadius? number
function RotarySelector:draw(x, y, radius, yRadius)
    if self.hide then return end

    -- set passed vars
    if x ~= nil then self.x = x end
    if y ~= nil then self.y = y end
    if radius ~= nil then self.radius = radius end
    if yRadius ~= nil then self.yRadius = yRadius end

    -- check if this is a circle
    if self.radius == self.yRadius or self.yRadius == nil then isCircle = true else isCircle = false end

    -- adjust for if we're drawing only some items
    if self.itemDrawDist ~= nil then
        -- probably don't touch this algorithm lol
        -- to break this down:
        -- (self.selection-(self.selectionRounded-self.itemDrawDist-1))     returns how many steps before the selection back to start
        -- -self.dirMult*                                                   inverts the direction of the steps if items are rendered clockwise, so that way they step back from the selection instead of forward
        -- *self.itemSpacing                                                converts that number of steps to the number of degrees before the selection to start
        -- +self.selectionDir                                               rotates everything by the selection direction offset
        -- +(((self.dirMult-1)*-0.5)*180)                                   adds 0 if items are rendered clockwise, and 180 if ccw. This is so that 0° is always the rightmost point of an ellipse, otherwise it's on the left when ccw.
        startPos = -self.dirMult*(self.selection-(self.selectionRounded-self.itemDrawDist-1))*self.itemSpacing+self.selectionDir+(((self.dirMult-1)*-0.5)*180)
        steps = self.itemDrawDist*2+1
        offset = self.itemDrawDist
    else
        startPos = -self.dirMult*(self.selection-self.selectionRounded)*self.itemSpacing+self.selectionDir+(((self.dirMult-1)*-0.5)*180)
        steps = self.itemNumber
        offset = 0
    end

    -- call the beforeDrawFunc
    self.beforeDrawFunc()

    -- test if we're a circle, and then use the arc stepping function to call all of the item draw functions
    if isCircle then
        startX, startY = pointFromCircle(self.x, self.y, self.radius, startPos)
        stepAcrossArc(self.x, self.y, startX, startY, steps, self.ctheta, self.stheta, function (x, y, _x, _y, i)
            index = steps-i+self.selectionRounded-offset
            if self.itemDrawDist == nil then
                index %= self.itemNumber
                index += 1
            end
            if index > self.itemNumber or index < 1 then return end
            self.itemDrawFunc(index, x, y)
        end)
    else
        startX, startY = pointFromEllipse(self.x, self.y, self.radius, self.yRadius, startPos)
        stepAcrossEllipseArc(self.x, self.y, startX, startY, self.radius, self.yRadius, steps, self.ctheta, self.stheta, function (x, y, _x, _y, i)
            index = steps-i+self.selectionRounded-offset
            if not self.clockwise then index = i+self.selectionRounded-offset end
            if self.itemDrawDist == nil then
                index %= self.itemNumber
                index += 1
            end
            if index > self.itemNumber or index < 1 then return end
            self.itemDrawFunc(index, x, y)
        end)
    end

end
--#endregion