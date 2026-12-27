--!strict
-- Background music: a short playlist in a new random order each time.

local SoundService = game:GetService("SoundService")

local Music = {}

local TRACKS = {
	1846927121, -- Saucepan Sally
	1839578771, -- Charming View Ukulele
	1839821481, -- Optimistic Side
	1835289964, -- Dancing Sparks
	1835291471, -- Time Flies
}
local VOLUME = 0.18

local sound: Sound
local isOn = true
local order: { number } = {}
local index = 0

local function shuffle()
	order = table.clone(TRACKS)
	for i = #order, 2, -1 do
		local j = math.random(1, i)
		order[i], order[j] = order[j], order[i]
	end
end

local function playNext()
	index += 1
	if index > #order then
		shuffle()
		index = 1
	end
	sound.SoundId = "rbxassetid://" .. order[index]
	sound.TimePosition = 0
	sound:Play()
end

-- Turns the music on or off. Returns true if it is on now.
function Music.toggle(): boolean
	isOn = not isOn
	sound.Volume = if isOn then VOLUME else 0
	return isOn
end

function Music.init()
	sound = Instance.new("Sound")
	sound.Name = "Music"
	sound.Volume = VOLUME
	sound.Parent = SoundService
	sound.Ended:Connect(function()
		task.wait(1.5)
		playNext()
	end)
	task.delay(2, playNext)
end

return Music
