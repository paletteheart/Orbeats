
class("TutorialSelector").extends(RotarySelector)

function TutorialSelector:init(itemNumber)
    TutorialSelector.super.init(self, itemNumber)
    self.selectionDir = -130
    self:setItemSpacing(27)
    self.loops = true
    self.quickNav = true
    self:toggleClockwise(false)
    self.itemDrawDist = 2
end