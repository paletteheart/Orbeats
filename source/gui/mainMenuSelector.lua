
class("MainMenuSelector").extends(RotarySelector)

function MainMenuSelector:init(itemNumber)
    MainMenuSelector.super.init(self, itemNumber)
    self.crankSensitivity = 1/90
    self.itemDrawDist = nil
    self:toggleAutoSpacing(true)
    print(tostring(self.itemDrawDist))
end