
class("SongSelector").extends(RotarySelector)

function SongSelector:init(itemNumber)
    SongSelector.super.init(self, itemNumber)
    self.loops = false
    self.quickNav = true
    self:setItemSpacing(8)
end