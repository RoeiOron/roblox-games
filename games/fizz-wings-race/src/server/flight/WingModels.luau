--!strict
-- Puts the right wings on a player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local WingForge = require(script.Parent.Parent.bottles.WingForge)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)

local WingModels = {}

-- Wings (WingForge models, see the header)
local function wingTemplate(id: string): Model?
	local folder = ReplicatedStorage:FindFirstChild("WingModels")
	if not folder then
		warn(
			"[FlightService] ReplicatedStorage.WingModels is missing: building it now (run WingForge.Build() in Edit and save)"
		)
		folder = WingForge.Build()
	end
	local model = (folder :: Instance):FindFirstChild(id)
	if not model then
		warn(`[FlightService] No wing model "{id}" in WingModels: using {F.Wings[1].Id}`)
		model = (folder :: Instance):FindFirstChild(F.Wings[1].Id)
	end
	return if model and model:IsA("Model") then model else nil
end

function WingModels.buildWings(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not humanoid or not (torso and torso:IsA("BasePart")) then
		return
	end
	local old = character:FindFirstChild("FlightWings")
	if old then
		old:Destroy()
	end
	local _, wing = FlightHelpers.GetGear(player)
	local template = wingTemplate(wing.Id)
	if not template then
		return
	end
	local rig = if humanoid.RigType == Enum.HumanoidRigType.R6 then "R6" else "R15"
	local session = FlightState.sessions[player]
	local spread = session ~= nil and session.state == "flying"
	local colorA = template:GetAttribute("TrailColorA")
	local colorB = template:GetAttribute("TrailColorB")
	local colors = ColorSequence.new(
		if typeof(colorA) == "Color3" then colorA else Color3.new(1, 1, 1),
		if typeof(colorB) == "Color3" then colorB else Color3.new(1, 1, 1)
	)
	local WT = F.WingTrail
	local model = Instance.new("Model")
	model.Name = "FlightWings"
	model:SetAttribute("WingsId", wing.Id)
	model:SetAttribute("Rig", rig)
	model:SetAttribute("Spread", spread)
	for _, sideName in ipairs({ "Right", "Left" }) do
		local source = template:FindFirstChild(sideName)
		if not (source and source:IsA("Model")) then
			continue
		end
		local side = source:Clone()
		local hinge = side:FindFirstChild("Hinge")
		if not (hinge and hinge:IsA("BasePart")) then
			side:Destroy()
			continue
		end
		local foldedC0 = WingForge.PoseC0(sideName, "Folded", rig)
		local spreadC0 = WingForge.PoseC0(sideName, "Spread", rig)
		-- put the clone where the weld will hold it BEFORE it enters the workspace: its WeldConstraints keep the offsets
		-- they see then (left at the template's origin, the plates end up studs away from the hinge)
		local target = torso.CFrame * (if spread then spreadC0 else foldedC0)
		local origin = hinge.CFrame
		for _, part in ipairs(side:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CFrame = target * origin:ToObjectSpace(part.CFrame)
			end
		end
		side.Parent = model
		local weld = Instance.new("Weld")
		weld.Name = if sideName == "Right" then "WingWeldR" else "WingWeldL"
		weld.Part0 = torso
		weld.Part1 = hinge
		weld.C0 = if spread then spreadC0 else foldedC0
		weld.C1 = CFrame.new()
		weld:SetAttribute("Side", sideName)
		weld:SetAttribute("FoldedC0", foldedC0)
		weld:SetAttribute("SpreadC0", spreadC0)
		weld.Parent = hinge
		local tip, mid = hinge:FindFirstChild("Tip"), hinge:FindFirstChild("Mid")
		if tip and mid and tip:IsA("Attachment") and mid:IsA("Attachment") then
			local trail = Instance.new("Trail")
			trail.Name = "WingTrail"
			trail.Attachment0 = tip
			trail.Attachment1 = mid
			trail.Color = colors
			trail.Lifetime = WT.Lifetime
			trail.LightEmission = WT.LightEmission
			trail.Transparency = NumberSequence.new(WT.Transparency, 1)
			trail.MinLength = WT.MinLength
			trail.Enabled = spread
			trail.Parent = hinge
		end
	end
	model.Parent = character
end

-- Spread in flight / Folded otherwise. Clients ease the welds (FlightController); C0 is also set here for anyone who
-- has no client animation yet.
function WingModels.setWingsSpread(player: Player, on: boolean)
	local character = player.Character
	local wings = character and character:FindFirstChild("FlightWings")
	if not wings then
		return
	end
	wings:SetAttribute("Spread", on)
	for _, d in ipairs(wings:GetDescendants()) do
		if d:IsA("Weld") then
			local c0 = d:GetAttribute(if on then "SpreadC0" else "FoldedC0")
			if typeof(c0) == "CFrame" then
				d.C0 = c0
			end
		elseif d:IsA("Trail") and d.Name == "WingTrail" then
			d.Enabled = on
		end
	end
end

return WingModels
