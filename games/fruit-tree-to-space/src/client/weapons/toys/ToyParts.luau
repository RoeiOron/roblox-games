--!strict
-- Helpers the toys share.

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer

local ToyParts = {}

ToyParts.FRUIT_ICON = {
	Apple = "🍎",
	Orange = "🍊",
	Mango = "🥭",
	Cherry = "🍒",
	["Raindrop Berry"] = "🫐",
	["Candy Puff"] = "🍬",
	Gem = "💎",
	["Moon Rock"] = "🌑",
	["Star Fruit"] = "⭐",
	["Mini Planet"] = "🪐",
}

function ToyParts.charParts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return char, hum, root
end

function ToyParts.toolNamed(name: string): (Tool?, boolean)
	local char = player.Character
	local t = char and char:FindFirstChild(name)
	if t and t:IsA("Tool") then
		return t, true
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	t = bp and bp:FindFirstChild(name)
	if t and t:IsA("Tool") then
		return t, false
	end
	return nil, false
end

function ToyParts.sound(list: { string }?, at: any, volume: number, speed: number?)
	if not list or #list == 0 then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = list[math.random(1, #list)]
	s.Volume = volume
	s.PlaybackSpeed = speed or (0.95 + math.random() * 0.1)
	s.RollOffMaxDistance = 140
	local holder
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = at
		holder.Parent = workspace.Terrain
		s.Parent = holder
	else
		s.Parent = at
	end
	s:Play()
	Debris:AddItem(holder or s, 3)
end

return ToyParts
