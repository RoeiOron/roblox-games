--!strict
-- Event trails and heads on the player.

local DataService = require(script.Parent.Parent.data.DataService)

local EventState = require(script.Parent.EventState)

local Costumes = {}

-- Cosmetics (owned forever, profile.cosmetics)
function Costumes.cosmeticsOf(p: any): any
	if type(p.cosmetics) ~= "table" then
		p.cosmetics = {}
	end
	local c = p.cosmetics
	if type(c.owned) ~= "table" then
		c.owned = {}
	end
	c.trail = if type(c.trail) == "string" then c.trail else ""
	c.hat = if type(c.hat) == "string" then c.hat else ""
	return c
end

local function clearLooks(character: Model)
	for _, name in ipairs({ "EventTrail", "EventHat" }) do
		local old = character:FindFirstChild(name, true)
		while old do
			old:Destroy()
			old = character:FindFirstChild(name, true)
		end
	end
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("EventHidden") ~= nil then
			d.Transparency = d:GetAttribute("EventHidden") :: number
			d:SetAttribute("EventHidden", nil)
		end
	end
end

local function addTrail(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	local spec = EventState.H.Cosmetics.GhostTrail
	if not (root and root:IsA("BasePart")) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "EventTrail"
	local a0 = Instance.new("Attachment")
	a0.Name = "EventTrailTop"
	a0.Position = Vector3.new(0, spec.Width / 2, 0.4)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "EventTrailBottom"
	a1.Position = Vector3.new(0, -spec.Width / 2, 0.4)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "GhostTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = spec.Lifetime
	trail.LightEmission = spec.LightEmission
	trail.Color = ColorSequence.new(spec.Colors[1], spec.Colors[2])
	trail.Transparency = NumberSequence.new(spec.Transparency, 1)
	trail.WidthScale = NumberSequence.new(1, 0.3)
	trail.FaceCamera = true
	trail.MinLength = 0.2
	trail.Parent = folder
	-- the attachments are named so clearLooks finds them; tag them with the folder so they go together
	a0:SetAttribute("EventTrail", true)
	a1:SetAttribute("EventTrail", true)
	folder.Parent = character
	folder.Destroying:Connect(function()
		a0:Destroy()
		a1:Destroy()
	end)
end

local function addPumpkinHead(character: Model)
	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	local spec = EventState.H.Cosmetics.PumpkinHead
	local s = math.max(head.Size.X, head.Size.Y, head.Size.Z) * spec.Scale
	local m = Instance.new("Model")
	m.Name = "EventHat"
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, neon: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = head.CFrame * offset
		p.Color = color
		p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Inlet
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.Parent = m
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = p
		weld.Parent = p
		return p
	end
	local h = s * 0.86
	piece("Pumpkin", Vector3.new(s, h, s * 0.9), CFrame.new(0, s * 0.04, 0), spec.Color)
	piece("Pumpkin", Vector3.new(s * 0.9, h * 1.06, s), CFrame.new(0, s * 0.04, 0), spec.Color)
	piece("Stem", Vector3.new(s * 0.14, s * 0.22, s * 0.14), CFrame.new(0, s * 0.04 + h * 0.5 + s * 0.08, 0), spec.Stem)
	local z = -s * 0.5 - 0.03
	for side = -1, 1, 2 do
		piece(
			"Eye",
			Vector3.new(s * 0.18, s * 0.15, 0.08),
			CFrame.new(side * s * 0.19, s * 0.15, z) * CFrame.Angles(0, 0, side * 0.4),
			spec.Eyes,
			true
		)
	end
	piece("Mouth", Vector3.new(s * 0.5, s * 0.12, 0.08), CFrame.new(0, -s * 0.14, z), spec.Eyes, true)
	m.Parent = character
	-- hide the head's own accessories (hair / hats) and face while the pumpkin is on (restored by clearLooks)
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Handle" and d.Parent and d.Parent:IsA("Accessory") then
			-- head accessories have an attachment named like one of the head's (HairAttachment, HatAttachment, Face…);
			-- the joint itself may be a Weld or (newer avatars) an AccessoryRigidConstraint, so it is not checked
			local attachedToHead = false
			for _, c in ipairs(d:GetChildren()) do
				if c:IsA("Attachment") and head:FindFirstChild(c.Name) then
					attachedToHead = true
				end
			end
			if attachedToHead then
				d:SetAttribute("EventHidden", d.Transparency)
				d.Transparency = 1
			end
		end
	end
	local face = head:FindFirstChildOfClass("Decal")
	if face then
		local old = face.Transparency
		face.Transparency = 1
		m.Destroying:Connect(function()
			if face.Parent then
				face.Transparency = old
			end
		end)
	end
end

function Costumes.applyLooks(player: Player)
	local character = player.Character
	local profile = DataService.Get(player)
	if not character or not profile then
		return
	end
	clearLooks(character)
	-- trail attachments live on the root part: remove any left from an earlier apply
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		for _, a in ipairs(root:GetChildren()) do
			if a:IsA("Attachment") and a:GetAttribute("EventTrail") then
				a:Destroy()
			end
		end
	end
	local c = Costumes.cosmeticsOf(profile)
	if c.trail == "GhostTrail" and c.owned.GhostTrail then
		addTrail(character)
	end
	if c.hat == "PumpkinHead" and c.owned.PumpkinHead then
		addPumpkinHead(character)
	end
end

return Costumes
