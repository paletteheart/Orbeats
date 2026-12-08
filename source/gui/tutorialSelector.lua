
class("TutorialSelector").extends(RotarySelector)

function TutorialSelector:init(itemNumber)
    TutorialSelector.super.init(self, itemNumber)
    self.selectionDir = -130
    self:setItemSpacing(20)
    self.loops = true
    self.quickNav = true
    self:toggleClockwise(false)
    self.crankSensitivity = 1/90
    self.itemDrawDist = 3
end