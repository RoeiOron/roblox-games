--!strict
-- CreepyCeiling: the shop floor had ~20 bright ceiling panels. Keep seven, tinted like old bulbs;
-- three of them flicker now and then. The rest go dark. Edits the live copy only, nothing is saved;
-- delete this script with the event.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end
if not require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on() then
	return nil
end
local station = workspace:WaitForChild("Station", 30)
local building = station and station:WaitForChild("Building", 30)
if not building then
	return nil
end
task.wait(2)

local KEEP: { [string]: boolean } = {
	["2,-8"] = true,
	["2,-44"] = true,
	["14,-20"] = true,
	["14,-55"] = true,
	["-19,-24"] = true,
	["-19,-54"] = true,
	["24,-32"] = true,
}
local FLICKER: { [string]: boolean } = { ["2,-44"] = true, ["14,-55"] = true, ["-19,-54"] = true }
local BULB = Color3.fromRGB(255, 196, 120)
local OFF = Color3.fromRGB(38, 38, 42)

local flickers: { { panel: BasePart, light: SurfaceLight, on: number } } = {}
for _, p in building:GetChildren() do
	if p:IsA("BasePart") and p.Name == "CeilingPanel" and p.Position.Y > 19.5 then
		local key = string.format("%d,%d", math.floor(p.Position.X + 0.5), math.floor(p.Position.Z + 0.5))
		local light = p:FindFirstChildOfClass("SurfaceLight")
		if KEEP[key] then
			p.Color = BULB
			if light then
				light.Color = BULB
				light.Brightness = 2.6
				light.Range = 34
				if FLICKER[key] then
					table.insert(flickers, { panel = p, light = light, on = 2.6 })
				end
			end
		else
			p.Material = Enum.Material.SmoothPlastic
			p.Color = OFF
			if light then
				light.Enabled = false
			end
		end
	end
end

local rng = Random.new()
for _, f in flickers do
	task.spawn(function()
		while f.panel.Parent do
			task.wait(rng:NextNumber(4, 14))
			for _ = 1, rng:NextInteger(2, 5) do
				f.light.Brightness = rng:NextNumber(0.1, 0.8)
				f.panel.Color = Color3.fromRGB(90, 70, 45)
				task.wait(rng:NextNumber(0.05, 0.18))
				f.light.Brightness = f.on
				f.panel.Color = BULB
				task.wait(rng:NextNumber(0.05, 0.25))
			end
		end
	end)
end

return nil
