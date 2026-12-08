
class("ListSelector").extends() -- should not be used directly, instead just acts as a base for other list-based selector classes

function ListSelector:setItemNumber(number)
    self.itemNumber = number
    if self.selectionRounded > self.itemNumber then self.selectionRounded = self.itemNumber end
end

function ListSelector:setSelection(number)
    self.selection = number
    self.selectionRounded = clamp(round(self.selection), 1, self.itemNumber)
    self.oldSelection = self.selectionRounded
end

function ListSelector:init(itemNumber)
    self.selection = 1
    self.selectionRounded = 1
    self.oldSelection = 1
    self:setItemNumber(itemNumber)
    self.crankSensitivity = 1/30 -- number between 0 and 1 that determines how sensitive it is to crank movement
    self.loops = true -- to loop the selection if you continue past the first/last item
    self.quickNav = false -- if true, allows you to hold left/right to quickly go through items
    self.active = true -- if false, will not update based on inputs
    self.selectionChangeFunc = function () playSound(sfx.switch) end -- is called when the rounded selection changes
end