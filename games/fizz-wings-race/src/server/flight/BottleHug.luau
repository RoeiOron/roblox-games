--!strict
-- How the character holds the bottle in the air.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Ragdoll = require(script.Parent.Parent.launch.Ragdoll)
local BottleService = require(script.Parent.Parent.bottles.BottleService)
local F = Config.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local WingModels = require(script.Parent.WingModels)

local BottleHug = {}

-- Hug: bottle under the body, arms round it, inflated, spraying (replicated to everyone)
local HUG = F.Hug
local SHOULDERS = {
	RightShoulder = "ArmRight",
	["Right Shoulder"] = "ArmRight",
	LeftShoulder = "ArmLeft",
	["Left Shoulder"] = "ArmLeft",
}

local function bottleParts(character: Model): (Model?, Weld?)
	local bottle = character:FindFirstChild(Config.BottleHold.ModelName)
	if not (bottle and bottle:IsA("Model")) then
		return nil, nil
	end
	local weld = bottle:FindFirstChild(Config.BottleHold.WeldName, true)
	return bottle, if weld and weld:IsA("Weld") then weld else nil
end

function BottleHug.setBottleSize(character: Model, fraction: number)
	local bottle, weld = bottleParts(character)
	if not bottle then
		return
	end
	local scale = 1 + (HUG.InflateFull - 1) * math.clamp(fraction, 0, 1)
	if math.abs(bottle:GetScale() - scale) > 0.005 then
		bottle:ScaleTo(scale)
	end
	if weld and weld:GetAttribute("Hugged") then
		weld.C0 = HUG.BottleC0 -- ScaleTo scales the joint offset too
		weld.C1 = CFrame.new()
	end
end

function BottleHug.setSpray(character: Model, boosting: boolean)
	local bottle = bottleParts(character)
	local spray = bottle and bottle:FindFirstChild("FlightSpray", true)
	if spray and spray:IsA("ParticleEmitter") then
		spray.Rate = if boosting then HUG.SprayBoostRate else HUG.SprayCruiseRate
	end
	local foam = bottle and bottle:FindFirstChild("FlightFoam", true)
	if foam and foam:IsA("ParticleEmitter") then
		foam.Rate = if boosting then (HUG.FoamBoostRate or 0) else (HUG.FoamCruiseRate or 0)
	end
end

function BottleHug.hug(player: Player, on: boolean, spread: boolean?)
	local character = player.Character
	if not character then
		return
	end
	-- course flights: wings spread exactly while the bottle is hugged (takeoff / restart -> end); hub hover: hugged, folded
	WingModels.setWingsSpread(player, if spread == nil then on else spread)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local bottle, weld = bottleParts(character)
	-- arms
	for _, d in ipairs(character:GetDescendants()) do
		local key = SHOULDERS[d.Name]
		if key and d:IsA("Motor6D") then
			local saved = d:GetAttribute("HugC0")
			if on then
				if typeof(saved) ~= "CFrame" then
					d:SetAttribute("HugC0", d.C0)
					saved = d.C0
				end
				d.C0 = (saved :: CFrame) * HUG[key]
			elseif typeof(saved) == "CFrame" then
				d.C0 = saved
				d:SetAttribute("HugC0", nil)
			end
		end
	end
	if not bottle then
		return
	end
	if on then
		if weld and torso and torso:IsA("BasePart") then
			weld:SetAttribute("Hugged", true)
			weld.Part0 = torso
		end
		BottleHug.setBottleSize(character, 1)
		if not bottle:FindFirstChild("FlightSpray", true) then
			local at = bottle:FindFirstChild("Nozzle", true) or bottle.PrimaryPart
			if at then
				local e = Instance.new("ParticleEmitter")
				e.Name = "FlightSpray"
				e.Texture = HUG.SprayTexture
				e.Color = HUG.SprayColor
				e.Speed = HUG.SpraySpeed
				e.Lifetime = HUG.SprayLifetime
				e.Size = NumberSequence.new(HUG.SpraySize, 0)
				e.Transparency = NumberSequence.new(0.15, 1)
				e.LightEmission = 0.5
				e.SpreadAngle = Vector2.new(14, 14)
				e.EmissionDirection = Enum.NormalId.Top
				e.Rate = HUG.SprayCruiseRate
				e.Parent = at
				if HUG.FoamTexture then
					-- foam sparkles fanning out of the cap (only while boosting)
					local foam = Instance.new("ParticleEmitter")
					foam.Name = "FlightFoam"
					foam.Texture = HUG.FoamTexture
					foam.Color = HUG.FoamColor
					foam.Speed = HUG.FoamSpeed
					foam.Lifetime = HUG.FoamLifetime
					foam.Size = NumberSequence.new(HUG.FoamSize, 0)
					foam.Transparency = NumberSequence.new(0, 1)
					foam.LightEmission = 0.9
					foam.SpreadAngle = Vector2.new(HUG.FoamSpread, HUG.FoamSpread)
					foam.EmissionDirection = Enum.NormalId.Top
					foam.Rate = HUG.FoamCruiseRate or 0
					foam.Parent = at
				end
			end
		end
	else
		local spray = bottle:FindFirstChild("FlightSpray", true)
		if spray then
			spray:Destroy()
		end
		local foam = bottle:FindFirstChild("FlightFoam", true)
		if foam then
			foam:Destroy()
		end
		if weld then
			weld:SetAttribute("Hugged", nil)
		end
		BottleHug.setBottleSize(character, 0)
		if weld and hand and hand:IsA("BasePart") then
			weld.Part0 = hand
			weld.C0 = Config.BottleHold.Grip
			weld.C1 = CFrame.new()
		end
		-- back to the Fizz bar's size level (Config.BottleSize): in the hand or standing beside you
		BottleService.ApplySize(player, false, true)
	end
end

function BottleHug.placeAt(player: Player, cframe: CFrame)
	local character, _, root = FlightHelpers.rootOf(player)
	if character and root then
		if workspace.StreamingEnabled then -- Far courses stream in around the target before the player arrives
			pcall(function()
				player:RequestStreamAroundAsync(cframe.Position, 6)
			end)
		end
		Ragdoll.Restore(character)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(cframe)
	end
end

return BottleHug
