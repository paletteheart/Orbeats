
class("MapSelector").extends(SongSelector)

function MapSelector:init(itemNumber)
    MapSelector.super.init(self, itemNumber)
    self.itemDrawDist = 2
    self.crankSensitivity = 1/45
    self.selectionChangeFunc = function ()
        playSound(sfx.tap)
    end
end