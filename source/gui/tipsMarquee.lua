
class("TipsMarquee").extends(TextMarquee)

function TipsMarquee:init(tipsList, font, duration)
    self.height = font:getHeight()
    self.textWidth, self.timerLength, self.textNum, self.state = 0, 0, 0, nil -- init
    self.tips = {}
    for i=#tipsList,1,-1 do
        self.tips[i] = self:createMarqueeImage(tipsList[i], font)
    end

    self.beforeDrawFunc = function (textWidth, height)
        return
    end
    self.y = 0
    self.duration = 20000
    if duration ~= nil then self.duration = duration end
end