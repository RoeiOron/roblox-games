--!strict
-- Builds a pair of wings by its number.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WingList = require(script.Parent.WingList)
local WingBuilder = require(script.Parent.WingBuilder)

local WingForge = {}

-- Poses (rotation order matches the preview: Ry * Rz * Rx)
local function rot(ryDeg, rzDeg, rxDeg)
	return CFrame.Angles(0, math.rad(ryDeg), 0)
		* CFrame.Angles(0, 0, math.rad(rzDeg))
		* CFrame.Angles(math.rad(rxDeg), 0, 0)
end

-- side: "Right" | "Left" · mode: "Folded" | "Spread" · rigType: "R15" | "R6"
function WingForge.PoseC0(side: string, mode: string, rigType: string?): CFrame
	local s = if side == "Right" then 1 else -1
	local h = WingList.HingeOffset[rigType or "R15"] or WingList.HingeOffset.R15
	local position = CFrame.new(h.X * s, h.Y, h.Z)
	if mode == "Spread" then
		-- out to the side, swept back ~28 degrees toward the feet, small dihedral
		return position * rot(-4 * s, 62 * s, -4)
	end
	-- Folded: closed like a split cape, tips slightly together, bottoms off the legs
	return position * rot(0, -3 * s, -7)
end

function WingForge.BuildTier(tier)
	local model = Instance.new("Model")
	model.Name = tier.Id
	WingBuilder.buildSide(tier, "Right").Parent = model
	WingBuilder.buildSide(tier, "Left").Parent = model
	model:SetAttribute("Scale", tier.Scale)
	model:SetAttribute("TrailColorA", tier.Trail[1])
	model:SetAttribute("TrailColorB", tier.Trail[2])
	return model
end

function WingForge.BuildEvent()
	local folder = ReplicatedStorage:FindFirstChild("WingModels")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "WingModels"
		folder.Parent = ReplicatedStorage
	end
	for _, tier in ipairs(WingList.EventTiers) do
		local old = (folder :: Instance):FindFirstChild(tier.Id)
		if old then
			old:Destroy()
		end
		WingForge.BuildTier(tier).Parent = folder
	end
	print(string.format("[WingForge] Built %d event wing tiers", #WingList.EventTiers))
	return folder
end

function WingForge.Build()
	local old = ReplicatedStorage:FindFirstChild("WingModels")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "WingModels"
	folder.Parent = ReplicatedStorage
	for _, tier in ipairs(WingList.Tiers) do
		WingForge.BuildTier(tier).Parent = folder
	end
	for _, tier in ipairs(WingList.EventTiers) do
		WingForge.BuildTier(tier).Parent = folder -- event wings are owned forever, so they stay in the full build too
	end
	print(
		string.format(
			"[WingForge] Built %d wing tiers in ReplicatedStorage.WingModels",
			#WingList.Tiers + #WingList.EventTiers
		)
	)
	return folder
end

WingForge.Tiers = WingList.Tiers
WingForge.EventTiers = WingList.EventTiers
WingForge.HingeOffset = WingList.HingeOffset

return WingForge
