local state = {}
local self = state

-- Editor settings
self.chart = {}                -- { {track=1, beat=1}, ... }
self.beatSpacing = 40
self.numTracks = 2
self.selectedTrack = 1
self.currentBeat = 1
self.currentSection = 0        -- 0-based
self.beatsPerSection = 4
self.playing = false
self.totalSections = 1         -- number of sections (auto-extended)
self.message = nil             -- temporary UI message
self.messageTimer = 0
self.bpm = 140
self.combo = 0
self.player = "kris"

self.songInstPath = nil
self.instrInstPath = nil
self.instrumentPath = nil

local hitWindowBeats = 0.8  -- beats around currentBeat

local function testPlaySound(sound, play)
    if not sound then return end
    if play then
        if play == "stop" then
            sound:stop()
            return
        end
        local seconds = (self.currentBeat - 1) * (60 / self.bpm)
        sound:seek(seconds)
        sound:play()
    else
        sound:pause()
    end
end

local function playSongMusic(play)
    testPlaySound(self.songInst, play)
    testPlaySound(self.instrumentInst, play)
    testPlaySound(self.instrument, play)
end

function self:load()
    self.font = love.graphics.newFont(18)
    self.trackWidth = 100
    self.startX = 200
    self.startY = 100
    self:importJSON()

    self.songInst = love.audio.newSource(self.songInstPath, "stream")
    self.instrumentInst = love.audio.newSource(self.instrInstPath, "stream")
    self.instrument = love.audio.newSource(self.instrumentPath, "stream")
    playSongMusic(true)
    self.playing = true
    self.characterPath = Utils:getPath("characters") .. self.characterPath

    sprm:makeLuaSprite(self.player, self.characterPath .. "/banjo")
    sprm:centerObject(self.player)
    sprm:loadFrame(self.player,"hitchord_1")
    sprm:loadFrame(self.player,"hitchordright_1")
    sprm:setObjectSize(self.player, 3, 3)

    sprm:makeLuaSprite("bg",Utils:getPath("images") .. "backgrounds/rhythmgame_bg_spotlights_3")
    sprm:setObjectOrder("bg", 0)
    sprm:centerObject("bg")
    self.notesImg = love.graphics.newImage(Utils:getPath("images") .. "notes/default/note.png")
    self.notesStrumImg = love.graphics.newImage(Utils:getPath("images") .. "notes/default/strum.png")
end

-- helper: clamp currentSection into valid range
local function clampSection()
    if self.totalSections < 1 then self.totalSections = 1 end
    if self.currentSection < 0 then self.currentSection = 0 end
    if self.currentSection > self.totalSections - 1 then
        self.currentSection = self.totalSections - 1
    end
end

-- helper: recompute totalSections from chart (useful after import/delete)
local function recomputeTotalSections()
    local maxBeat = 0
    for _, n in ipairs(self.chart) do
        if n.beat and n.beat > maxBeat then maxBeat = n.beat end
    end
    local needed = math.ceil(maxBeat / self.beatsPerSection)
    self.totalSections = math.max(1, needed)
    clampSection()
end

function self:update(dt)
    if self.playing then
        if self.songInst then
            local seconds = self.songInst:tell()
            self.currentBeat = seconds * (self.bpm / 60) + 1
            self.currentSection = math.floor((self.currentBeat - 1) / self.beatsPerSection)
            for i = #self.chart,1,-1 do
                local note = self.chart[i]
                if note.beat < self.currentBeat - hitWindowBeats then
                    self:miss(note)
                    table.remove(self.chart, i)
                end
            end
        end
    end
end

function self:draw()
    love.graphics.setFont(self.font)
    love.graphics.setColor(1,1,1)

    local visibleBeat = self.currentBeat - (self.currentSection * self.beatsPerSection)
    local playheadY = self.startY / 2

    local tracksXs = {}
    -- love.graphics.line(self.startX, playheadY, self.startX + self.numTracks*self.trackWidth, playheadY)
    for track = 1, self.numTracks do
        local x = self.startX + (track-1)*self.trackWidth + self.trackWidth/2 - 10
        table.insert(tracksXs, x)
    end
    for _, note in ipairs(self.chart) do
        local x = tracksXs[note.track]
        local beatOffset = note.beat - self.currentBeat
        local y = playheadY + beatOffset * self.beatSpacing

        -- Only draw notes inside visible area
        if y >= self.startY - 200 and y <= self.startY + love.graphics:getHeight() then
            love.graphics.setColor(1,1,1)
            love.graphics.draw(self.notesImg, x, y, 0, 2, 2)
            --love.graphics.rectangle("fill", x, y, 20, 20)
        end
    end

    -- Draw tracks
    if tracksXs then
        for i,trackX in ipairs(tracksXs) do
            local x = trackX
            love.graphics.draw(self.notesStrumImg, x, playheadY, 0, 2, 2)
        end
    end

    love.graphics.setColor(1,0,0)
    if self.combo > 0 then
        love.graphics.setColor(1,1,1)
        local comboScale = 3 * (self.combo / 600) + 1
        love.graphics.print("Combo\nx" .. self.combo, (love.graphics:getWidth() / 2) + 50, (love.graphics:getHeight() / 2), 0, comboScale, comboScale)
    end
end

function self:hit(note)
    local track = note.track
    print("Hit note at beat", note.beat)
    self.combo = self.combo + 1
    if track == 1 then
        sprm:playFrame(self.player, "hitchord_1")
    else
        sprm:playFrame(self.player, "hitchordright_1")
    end
    self.instrument:setVolume(1)
    self.instrumentInst:setVolume(1)
end

function self:miss(note)
    if note then
        print("Missed note", note.beat)
    else
        print("Missed")
    end
    self.combo = 0
    self.instrument:setVolume(0)
    self.instrumentInst:setVolume(0)
end

function self:checkHit(track)
    track = track or self.selectedTrack
    for i, note in ipairs(self.chart) do
        if note.track == track then
            local diff = note.beat - self.currentBeat
            if math.abs(diff) <= hitWindowBeats then
                -- Hit!
                self:hit(note)
                table.remove(self.chart, i) -- remove note if you want
                return
            end
        end
    end

    self:miss()
end

function self:keypressed(key)
    if key == "left" or key == "z" then
        self:checkHit(1)
    elseif key == "right" or key == "x" then
        self:checkHit(2)
    elseif key == "escape" then
        playSongMusic("stop")
        stateManager:loadState("menu")
    end
    clampSection()
end

-- importJSON(filename) reads file and parses values produced by exportJSON
function self:importJSON(filename)
    filename = filename or "chart.json"
    if not love.filesystem.getInfo(filename) then
        return
    end

    local contents, err = love.filesystem.read(filename)
    if not contents then
        return
    end

    local newChart = json.decode(contents)

    self.bpm = newChart.bpm
    self.beatsPerSections = newChart.beatPerSections
    self.numTracks = newChart.numTracks
    self.songInstPath = newChart.songInst
    self.instrInstPath = newChart.instrInst
    self.instrumentPath = newChart.instrument
    self.characterPath = newChart.charPath

    self.chart = newChart.chart
    recomputeTotalSections()
end

return self