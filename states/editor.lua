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
self.noteSpacing = 4
self.bpm = 140

self.songInstPath = nil
self.instrInstPath = nil
self.instrumentPath = nil

-- Dragging state
self.draggingPlayhead = false

function self:load()
    self.font = love.graphics.newFont(18)
    self.trackWidth = 100
    self.startX = 200
    self.startY = 100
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

-- helper: set temporary on-screen message
local function setMessage(msg, duration)
    self.message = msg
    self.messageTimer = duration or 2
end

function self:update(dt)
    if self.playing and not self.draggingPlayhead then
        self.currentBeat = self.currentBeat + dt * 2
        
        -- When playing
        if self.songInst then
            local seconds = self.songInst:tell()
            self.currentBeat = seconds * (self.bpm / 60) + 1
        end

        local sectionBeatStart = self.currentSection * self.beatsPerSection
        local sectionBeatEnd = sectionBeatStart + self.beatsPerSection - 1

        if self.currentBeat < sectionBeatStart then
            self.currentSection = math.floor((self.currentBeat-1) / self.beatsPerSection)
        elseif self.currentBeat > sectionBeatEnd then
            self.currentSection = math.floor((self.currentBeat-1) / self.beatsPerSection)
        end
    end

    if self.message then
        self.messageTimer = self.messageTimer - dt
        if self.messageTimer <= 0 then
            self.message = nil
            self.messageTimer = 0
        end
    end
end

function self:draw()
    love.graphics.setFont(self.font)
    love.graphics.setColor(1,1,1)

    -- Draw tracks
    for track = 1, self.numTracks do
        if self.selectedTrack == track then
            love.graphics.setColor(1, 1, 0) -- Highlight selected option
        else
            love.graphics.setColor(1, 1, 1)
        end
        local x = self.startX + (track-1)*self.trackWidth
        love.graphics.rectangle("line", x, self.startY, self.trackWidth, self.beatsPerSection * self.beatSpacing)
    end
    love.graphics.setColor(1, 1, 1)

    -- Draw notes only in current section
    for i, note in ipairs(self.chart) do
        local noteSection = math.floor((note.beat - 1) / self.beatsPerSection)
        if noteSection == self.currentSection then
            local beatInSection = ((note.beat - 1) % self.beatsPerSection) + 1
            local y = self.startY + (beatInSection - 1) * self.beatSpacing
            local x = self.startX + (note.track - 1) * self.trackWidth + self.trackWidth/2 - 10
            love.graphics.rectangle("fill", x, y, 20, 20)
        end
    end

    -- Playhead (visibleBeat is beat index inside visible section)
    local visibleBeat = self.currentBeat - (self.currentSection * self.beatsPerSection)
    local playheadY = self.startY + (visibleBeat - 1) * self.beatSpacing

    love.graphics.setColor(1,0,0)
    if visibleBeat >= 0 and visibleBeat <= self.beatsPerSection + 1 then
        love.graphics.line(self.startX, playheadY, self.startX + self.numTracks*self.trackWidth, playheadY)
    end

    love.graphics.setColor(1,1,1)
    love.graphics.print("Section: "..(self.currentSection+1).." / "..self.totalSections, 50, 20)
    love.graphics.print("Drag red line | Left-click: add note | Right-click: delete note", 50, 50)
    love.graphics.print("Arrows: select track | Up/Down: scroll sections | Space: add note at playhead", 50, 72)
    love.graphics.print("E: export JSON | I: import JSON", 50, 94)

    if self.message then
        love.graphics.setColor(0,0,0,0.6)
        love.graphics.rectangle("fill", 400, 20, 300, 30)
        love.graphics.setColor(1,1,1)
        love.graphics.print(self.message, 406, 24)
    end
end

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

function self:placeBeat(track)
    track = track or self.selectedTrack
    local beat = self.currentBeat
    table.insert(self.chart, {track = track, beat = beat})
    -- update totalSections if needed
    local noteSection = math.floor((beat - 1) / self.beatsPerSection)
    if noteSection + 1 > self.totalSections then
        self.totalSections = noteSection + 1
    end
end

function self:keypressed(key)
    if self.draggingPlayhead then return end
    local songPath = "assets/music/sharpshooter/"

    if key == "left" then
        if not love.keyboard.isDown("lctrl") then
            self.selectedTrack = math.max(1, self.selectedTrack - 1)
        end

    elseif key == "right" then
        if not love.keyboard.isDown("lctrl") then
            self.selectedTrack = math.min(self.numTracks, self.selectedTrack + 1)
        end

    elseif key == "space" then
        self:placeBeat()

    elseif key == "backspace" then
        self.playing = false
        self.currentBeat = 1
        playSongMusic("stop")

    elseif key == "escape" then
        stateManager:loadState("menu")

    elseif key == "p" then
        self.playing = not self.playing

        if self.playing then
            playSongMusic(true)
        else
            playSongMusic(false)
        end

    elseif key == "up" then
        self.currentSection = math.max(0, self.currentSection - 1)

    elseif key == "down" then
        self.currentSection = self.currentSection + 1

    elseif key == "e" then
        -- export to chart.json
        self:exportJSON("chart.json")

    elseif key == "i" then
        self:importJSON("chart.json")

    elseif key == "1" then
        if self.songInst then
            self.songInst:stop()
        end
        self.songInstPath = songPath .. "mus_sharpshooter/mus_sharpshooter.ogg"
        self.songInst = love.audio.newSource(self.songInstPath, "stream")

    elseif key == "2" then
        if self.instrumentInst then
            self.instrumentInst:stop()
        end
        self.instrInstPath = songPath .. "mus_minigame_banjo_inst/mus_minigame_banjo_inst.ogg"
        self.instrumentInst = love.audio.newSource(self.instrInstPath, "stream")

    elseif key == "3" then
        if self.instrument then
            self.instrument:stop()
        end
        self.instrumentPath = songPath .. "mus_minigame_banjo_banjo/mus_minigame_banjo_banjo.ogg"
        self.instrument = love.audio.newSource(self.instrumentPath, "stream")
    end

    if love.keyboard.isDown("lctrl") then
        if key == "left" then
            self:placeBeat(1)
        elseif key == "right" then
            self:placeBeat(2)
        end
    end
    clampSection()
end

-- delete note helper: remove first matching note at same track+beat
local function removeNoteAt(track, beat)
    for i = #self.chart, 1, -1 do
        local n = self.chart[i]
        if n.track == track and n.beat == beat then
            table.remove(self.chart, i)
            return true
        end
    end
    return false
end

function self:mousepressed(x, y, button)
    if button == 1 then
        -- Left click: check playhead drag OR add note
        local visibleBeat = self.currentBeat - (self.currentSection * self.beatsPerSection)
        local playheadY = self.startY + (visibleBeat - 1) * self.beatSpacing

        if math.abs(y - playheadY) <= 8 then
            -- begin dragging playhead
            self.draggingPlayhead = true
            self.playing = false
            return
        end

        -- Place note if inside track area
        if x >= self.startX and x <= self.startX + self.numTracks*self.trackWidth
        and y >= self.startY and y <= self.startY + self.beatsPerSection * self.beatSpacing then

            local track = math.floor((x - self.startX) / self.trackWidth) + 1
            local beatInSection = math.floor((y - self.startY) / self.beatSpacing + 0.5) + 1
            beatInSection = math.max(1, math.min(self.beatsPerSection, beatInSection))
            local beat = beatInSection + (self.currentSection * self.beatsPerSection)

            table.insert(self.chart, {track = track, beat = beat})

            -- Auto-extend totalSections if needed
            local noteSection = math.floor((beat - 1) / self.beatsPerSection)
            if noteSection + 1 > self.totalSections then
                self.totalSections = noteSection + 1
            end
        end

    elseif button == 2 then
        -- Right click: attempt to delete a note at this position
        if x >= self.startX and x <= self.startX + self.numTracks*self.trackWidth
        and y >= self.startY and y <= self.startY + self.beatsPerSection * self.beatSpacing then

            local track = math.floor((x - self.startX) / self.trackWidth) + 1
            local beatInSection = math.floor((y - self.startY) / self.beatSpacing + 0.5) + 1
            beatInSection = math.max(1, math.min(self.beatsPerSection, beatInSection))
            local beat = beatInSection + (self.currentSection * self.beatsPerSection)

            local removed = removeNoteAt(track, beat)
            if removed then
                recomputeTotalSections()
                setMessage("Note deleted", 1.2)
            else
                setMessage("No note found here", 1.2)
            end
        end
    end
end

function self:mousemoved(x, y, dx, dy)
    if self.draggingPlayhead then
        local beatInSection = (y - self.startY) / self.beatSpacing + 1
        -- convert to global beat across sections
        self.currentBeat = math.max(1, beatInSection + self.currentSection * self.beatsPerSection)
    end
end

function self:mousereleased(x, y, button)
    if button == 1 and self.draggingPlayhead then
        self.currentBeat = math.max(1, math.floor(self.currentBeat + 0.5))
        self.draggingPlayhead = false
    end
end

-- JSON export/import (simple serializer/parser adequate for our data)
-- exportJSON(filename) writes beatsPerSection, numTracks, chart array to JSON
function self:exportJSON(filename)
    filename = filename or "chart.json"
    -- build JSON string
    local chr = {}

    for i, n in ipairs(self.chart) do
        local line = {
            track = n.track,
            beat = n.beat
        }
        table.insert(chr, line)
    end

    local parts = {
        bpm = self.bpm,
        beatsPerSection = self.beatsPerSection,
        numTracks = self.numTracks,
        chart = chr,
        songInst = self.songInstPath,
        instrInst = self.instrInstPath,
        instrument = self.instrumentPath
    }
    local json = json.encode(parts)

    local success, err = love.filesystem.write(filename, json)
    if success then
        setMessage("Exported to "..filename, 1.8)
    else
        setMessage("Export failed: "..tostring(err), 2.5)
    end
end

-- importJSON(filename) reads file and parses values produced by exportJSON
function self:importJSON(filename)
    filename = filename or "chart.json"
    if not love.filesystem.getInfo(filename) then
        setMessage("File not found: "..filename, 2.0)
        return
    end

    local contents, err = love.filesystem.read(filename)
    if not contents then
        setMessage("Read failed: "..tostring(err), 2.5)
        return
    end

    local newChart = json.decode(contents)

    self.chart = newChart.chart
    recomputeTotalSections()
    setMessage("Imported "..tostring(#self.chart).." notes from "..filename, 2.0)
end

return self