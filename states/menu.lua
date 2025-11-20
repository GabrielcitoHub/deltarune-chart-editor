local state = {}
local self = state

-- Menu options
self.options = {"New Chart", "Load Chart", "Options", "Exit"}
self.selected = 1

function self:load()
    -- You can load fonts, images, or sounds here
    self.font = love.graphics.newFont(24)
end

function self:update(dt)
    -- Nothing dynamic yet, but you could animate the menu
end

function self:draw()
    love.graphics.setFont(self.font)
    
    local startY = 200
    local spacing = 40
    
    for i, option in ipairs(self.options) do
        if i == self.selected then
            love.graphics.setColor(1, 1, 0) -- Highlight selected option
        else
            love.graphics.setColor(1, 1, 1)
        end
        love.graphics.print(option, 300, startY + (i-1) * spacing)
    end
end

function self:keypressed(key)
    if key == "up" then
        self.selected = self.selected - 1
        if self.selected < 1 then self.selected = #self.options end
    elseif key == "down" then
        self.selected = self.selected + 1
        if self.selected > #self.options then self.selected = 1 end
    elseif key == "return" then
        local choice = self.options[self.selected]
        if choice == "New Chart" then
            stateManager:loadState("editor")
            -- switch to game state here
        elseif choice == "Load Chart" then
            stateManager:loadState("player")
        elseif choice == "Options" then
            print("Opening options...")
            stateManager:loadState("options")
        elseif choice == "Exit" then
            love.event.quit()
        end
    end
end

return self