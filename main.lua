_G.json = require "libs.json"
Timer = require "libs.timer"
Utils = require "libs.utils"
_G.sprm = require "libs.sprite"
_G.stateManager = require "libs.stateManager"
_G.soundManager= require "libs.soundManager"
soundManager:setFolder("sound","assets/sounds")
FPS = require("libs/FPS")

_G.settings = {}

local function setupStateManager(stsManager)
    if not stsManager then return end
    function stsManager:load(state)
        sprm:clearSprites() -- it was kind of interesting to see thing overlap over lol
        --i know lol
    end
end

function _G.loadSettings(cfg)
    for _,opt in ipairs(cfg) do
        local name = opt.name
        local value = opt.value

        settings[name] = value
    end
end

function love.load()
    love.graphics.setDefaultFilter("nearest","nearest")
    setupStateManager(stateManager)
    stateManager:loadState("options")

    stateManager:loadState("menu")
end

function love.update(dt)
    sprm:update(dt)
    Timer.update(dt)
    stateManager:update(dt)
    Utils:updateTweens(dt)
end

function love.keypressed(key)
    stateManager:keypressed(key)
end

function love.mousepressed(x, y, button)
    stateManager:mousepressed(x,y,button)
end

function love.mousemoved(x, y, dx, dy)
    stateManager:mousemoved(x,y,dx,dy)
end

function love.mousereleased(x, y, button)
    stateManager:mousereleased(x,y,button)
end

function love.draw()
    sprm:draw()
    stateManager:draw()

    -- FPS
    if not settings["Show FPS"] then return end
    local fps = FPS:getFps()

    if fps < 10 then
        love.graphics.setColor(1, 0, 0)
    elseif fps < 20 then
        love.graphics.setColor(1, 0.5, 0.5)
    else
        love.graphics.setColor(1, 1, 1)
    end

    love.graphics.print("FPS: "..fps, 0, 0)

    love.graphics.setColor(1, 1, 1)
end