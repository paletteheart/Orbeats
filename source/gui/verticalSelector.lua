
local pd <const> = playdate
local gfx <const> = pd.graphics

local abs <const> = math.abs
local min <const> = math.min


class("VerticalSelector").extends(ListSelector)

function VerticalSelector:init(itemNumber)
    VerticalSelector.super.init(self, itemNumber)

    self.x = 0
    self.y = 0
    self.moveItems = false -- if true, items move to the selection at the selector's position instead of the selection moving between them.
    self.centerItems = false -- if true, items will be centered vertically about the selector's Y. Does nothing if moveItems is true
    self.itemSpacing = 20 -- the number of pixels between each item
    self.itemDrawDist = nil -- if set to an integer, will only draw items up to that number away from the current selection
    self.beforeDrawFunc = function (x, y) return end -- is called before drawing any items, good for setting variables or graphics settings before drawing
    self.itemDrawFunc = function (i, x, y) return end -- will have the item's x and y passed as arguments
    self.hide = false -- if true will draw nothing
end

local upHeldFor, downHeldFor = 0, 0
function VerticalSelector:update()
    -- if active, respond to input
    if self.active then
        -- update how long left and right has been held
        if self.quickNav then
            if upHeld then
                upHeldFor += 1
            else
                upHeldFor = 0
            end
            if downHeld then
                downHeldFor += 1
            else
                downHeldFor = 0
            end
        end
        
        -- update the selection based on cranking and left/right presses
        if upPressed or upHeldFor > 15 then
            self.selection = round(self.selection)-0.51
        end
        if downPressed or downHeldFor > 15 then
            self.selection = round(self.selection)+0.51
        end
        self.selection += crankChange*self.crankSensitivity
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

    -- move the selection to the nearest integer if not moving the crank or inactive, or if past the edge of the list if it doesn't loop
    if (not self.active or abs(crankChange) < 0.1) or (not self.loops and (self.selection > self.itemNumber or self.selection < 1)) then
        self.selection = closeDistance(self.selection, self.selectionRounded, 0.3)
    end

    -- check if the selection has changed
    if self.selectionRounded ~= self.oldSelection then
        self.selectionChangeFunc()
        self.oldSelection = self.selectionRounded
    end
end

local itemY
local loopNum
local index
function VerticalSelector:draw(newx, newy)
    if self.hide then return end

    -- set passed vars
    if newx ~= nil then self.x = newx end
    if newy ~= nil then self.y = newy end

    -- find where to start drawing from
    if not self.moveItems and not self.centerItems then itemY = self.y else
        if self.moveItems then
            if self.itemDrawDist == nil then
                itemY = self.y-(self.selectionRounded-1)*self.itemSpacing
            else
                itemY = self.y-min(self.itemDrawDist, self.selectionRounded-1)*self.itemSpacing
            end
        else
            itemY = self.y-(self.itemNumber*self.itemSpacing)*0.5
        end
    end

    -- set how many loops to do
    if self.itemDrawDist ~= nil then loopNum = self.itemDrawDist*2+1
    else loopNum = self.itemNumber end

    -- call the beforeDrawFunc
    self.beforeDrawFunc(self.x, itemY)

    -- loop through the items and call the draw function
    for i=1,loopNum do
        -- figure out the item's index
        if self.itemDrawDist == nil then index = i
        else index = i+self.selectionRounded-self.itemDrawDist-1 end

        self.itemDrawFunc(index, self.x, itemY)

        itemY += self.itemSpacing
    end

end