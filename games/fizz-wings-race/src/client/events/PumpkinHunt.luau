--!strict
-- Hidden pumpkins: dark until you find them.

local Workspace = game:GetService("Workspace")

local EventState = require(script.Parent.EventState)

local PumpkinHunt = {}

local function huntFolder(): Instance?
	local event = Workspace:FindFirstChild("Event")
	local hw = event and event:FindFirstChild("Halloween")
	return hw and hw:FindFirstChild("Hunt")
end

-- a hunt pumpkin is DARK until YOU find it, then its eyes + mouth light up (only on your screen: local
-- property changes)
function PumpkinHunt.refreshHuntVisibility()
	local folder = huntFolder()
	if not folder then
		return
	end
	local found = EventState.foundToday()
	local lightOn = not EventState.lowFx()
	for _, m in ipairs(folder:GetChildren()) do
		local id = m:GetAttribute("HuntId")
		local lit = type(id) == "string" and found[id] == true
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 0
				local dark, glow = p:GetAttribute("DarkColor"), p:GetAttribute("LitColor")
				if typeof(dark) == "Color3" and typeof(glow) == "Color3" then
					p.Color = if lit then glow else dark
					local mat = p:GetAttribute("LitMaterial")
					if type(mat) == "string" and (Enum.Material :: any)[mat] then
						p.Material = if lit then (Enum.Material :: any)[mat] else Enum.Material.SmoothPlastic
					end
				end
			elseif p:IsA("PointLight") and p.Name == "HuntGlow" then
				p.Enabled = lit and lightOn
			end
		end
	end
end

function PumpkinHunt.applyLights()
	local event = Workspace:FindFirstChild("Event")
	if not event then
		return
	end
	local on = not EventState.lowFx()
	for _, d in ipairs(event:GetDescendants()) do
		if d:IsA("PointLight") and d.Name ~= "HuntGlow" then -- (the hunt pumpkin lights follow the found state, refreshHuntVisibility)
			d.Enabled = on
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = on or d.Name ~= "Steam"
		end
	end
end

local asked: { [string]: number } = {}
function PumpkinHunt.huntTick()
	local folder = huntFolder()
	local character = EventState.localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not folder or not (root and root:IsA("BasePart")) then
		return
	end
	local found = EventState.foundToday()
	local reach = EventState.H.Sources.HuntRadius * 0.8
	for _, m in ipairs(folder:GetChildren()) do
		local id = m:GetAttribute("HuntId")
		if type(id) == "string" and not found[id] and m:IsA("Model") then
			local pivot = m:GetPivot().Position
			if (pivot - root.Position).Magnitude <= reach and os.clock() - (asked[id] or -math.huge) > 2 then
				asked[id] = os.clock()
				EventState.remotes.EventAction:FireServer("Hunt", id)
			end
		end
	end
end

return PumpkinHunt
