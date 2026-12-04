
class("MapSelector").extends(SongSelector)

function MapSelector:init(itemNumber)
    MapSelector.super.init(self, itemNumber)
    self.itemDrawDist = 2
    self.selectionChangeFunc = function ()
        sfx.tap:play()
    end
end