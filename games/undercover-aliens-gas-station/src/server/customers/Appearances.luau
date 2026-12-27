--!strict
-- Appearances: the walk-in customers. Real-looking people (Roblox Man / Woman / classic bodies in ordinary
-- clothes) with weird faces, odd wigs and the occasional mask customers. Every customer rolls a new
-- combination
--   body   Man, Woman or classic blocky body; slightly odd proportions (big heads, wide, short, tall)
--   clothes a random shirt + pants (Hawaiian, flannel, sweater vest, ugly sweater, dad shirt... jeans,
--          cargo shorts, sweatpants, khakis, overalls)
--   face   a classic Roblox face decal (Drool, Epic Face, Stare, Zombie, Fang, Facepalm, Chubs...) on a
--          classic head shape (normal, wide, tall or big); the default head has its face baked into
--          the mesh, so it is hidden behind that head
--   wig    mullet, afro, messy hair, buns, mohawk, bowl cut, ponytail... or bald
--   extras glasses, moustache, beard, clown nose, eyepatch, monocle, sunglasses, a hat, sometimes a mask
-- Catalog ids were checked in Studio (MarketplaceService:GetProductInfo / AvatarEditorService search).
-- If an item ever fails to load, the customer is rebuilt without accessories and clothes.
-- Each customer is tagged with colour traits for the Camera's daily photo tasks (model attributes Hair / Top /
-- Bottom), from the colour each wig, shirt and pair of pants was labelled with (rendered and checked in Studio).

local Players = game:GetService("Players")

local Weirdos = {}

local SKIN = {
	Color3.fromRGB(255, 220, 177),
	Color3.fromRGB(240, 196, 160),
	Color3.fromRGB(224, 172, 105),
	Color3.fromRGB(198, 134, 66),
	Color3.fromRGB(141, 85, 36),
	Color3.fromRGB(250, 170, 150), -- sunburnt
	Color3.fromRGB(236, 230, 214), -- pasty
}

-- face decal textures (image ids of classic faces)
local FACES = {
	7074882, -- Drool
	42070872, -- Epic Face
	8560915, -- Stare
	629906620, -- Emotionally Distressed Zombie
	7075130, -- Fang
	7074827, -- Classic Vampire
	30394593, -- Facepalm
	7076096, -- Chubs
	15431991, -- :3
	7317691, -- :-o
	20722053, -- Shiny Teeth
	398670843, -- Nouveau George
	7699086, -- Silly Fun
	12145059, -- Freckles
	7074780, -- Check It
	7074749, -- Chill
	8329438, -- Stitchface
	23931977, -- Awkward
	26424652, -- Know-It-All Grin
	21635489, -- Hmmm
	7131857, -- Not Amused
	66329905, -- Sing
}

-- classic head shapes (SpecialMesh Head scale): normal, big, wide, tall and thin
local HEADS = {
	Vector3.new(1, 1, 1),
	Vector3.new(1, 1, 1),
	Vector3.new(1.2, 1.2, 1.2),
	Vector3.new(1.3, 0.95, 1.1),
	Vector3.new(0.75, 1.25, 1),
}

local BODIES = {
	man = { 86500008, 86500036, 86500054, 86500064, 86500078 }, -- torso, right arm, left arm, left leg, right leg
	woman = { 86499666, 86499698, 86499716, 86499753, 86499793 },
}

-- { catalog id, colour trait }
type Item = { number | string }
local SHIRTS: { Item } = {
	{ 18456643474, "blue" },
	{ 13422622000, "blue" },
	{ 5606971976, "red" },
	{ 9713756211, "grey" },
	{ 17460162387, "red" },
	{ 10446914553, "white" },
	{ 7817471255, "black" },
	{ 11895231769, "brown" },
	{ 9115218784, "white" },
	{ 15982469743, "black" },
	{ 6074085214, "green" },
	{ 11265939136, "blue" },
	{ 5205337657, "black" },
	{ 6109145821, "black" },
}
local PANTS: { Item } = {
	{ 10878429510, "black" },
	{ 10528535215, "black" },
	{ 12232183567, "blue" },
	{ 12574395860, "beige" },
	{ 13907471292, "beige" },
	{ 12068155904, "beige" },
	{ 15428785681, "black" },
	{ 16477977203, "black" },
	{ 18898605089, "beige" },
	{ 6537297269, "grey" },
	{ 5183219146, "blue" },
	{ 1009081226, "blue" },
}
local HAIR: { Item } = {
	{ 16131017, "blonde" },
	{ 21354886, "black" },
	{ 163500995, "brown" },
	{ 5122268150, "brown" },
	{ 9244125859, "blonde" },
	{ 7193451306, "brown" },
	{ 9244131570, "red" },
	{ 7193450455, "black" },
	{ 26658141, "brown" },
	{ 25308317, "orange" },
	{ 80922251, "black" },
	{ 343584973, "brown" },
	{ 62724852, "red" },
	{ 1180422807, "brown" },
	{ 295453051, "black" },
	{ 30390998, "brown" },
	{ 376527350, "black" },
	{ 1708329071, "black" },
	{ 9244008307, "blonde" },
	{ 7193405096, "black" },
}
local HAIR_CHANCE = 0.85

export type Traits = { hair: string?, top: string?, bottom: string? }
local FACE_ACC = {
	62690529,
	121390054,
	12520031,
	987022351,
	2103274031,
	10648433228,
	461493477,
	3711336972,
	323418594,
	1241185542,
	74970669,
	144506397,
	30390853,
	52452708,
	2506343976,
	28118772,
}
local MASKS = { 1536058591, 3210207381, 151796282 }
local HATS = {
	295458132,
	67312131,
	60662813,
	236398978,
	111903602,
	40493160,
	1029597,
	19398835,
	26297003,
	236398668,
	119085213,
	108149902,
	152192183,
}

local function pick<T>(rng: Random, t: { T }): T
	return t[rng:NextInteger(1, #t)]
end

local function chance(rng: Random, p: number): boolean
	return rng:NextNumber() < p
end

function Weirdos.description(rng: Random): (HumanoidDescription, Color3, Traits)
	local d = Instance.new("HumanoidDescription")
	local roll = rng:NextNumber()
	local body = if roll < 0.45 then BODIES.man elseif roll < 0.9 then BODIES.woman else nil
	if body then
		d.Torso, d.RightArm, d.LeftArm, d.LeftLeg, d.RightLeg = body[1], body[2], body[3], body[4], body[5]
	end
	local skin = pick(rng, SKIN)
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor =
		skin, skin, skin, skin, skin, skin
	local traits: Traits = {}
	local shirt, pants = pick(rng, SHIRTS), pick(rng, PANTS)
	d.Shirt, traits.top = shirt[1] :: number, shirt[2] :: string
	d.Pants, traits.bottom = pants[1] :: number, pants[2] :: string
	if chance(rng, HAIR_CHANCE) then
		local hair = pick(rng, HAIR)
		d.HairAccessory, traits.hair = tostring(hair[1]), hair[2] :: string
	end
	if chance(rng, 0.08) then
		d.FaceAccessory = tostring(pick(rng, MASKS))
	elseif chance(rng, 0.5) then
		d.FaceAccessory = tostring(pick(rng, FACE_ACC))
	end
	if chance(rng, 0.25) then
		d.HatAccessory = tostring(pick(rng, HATS))
	end
	-- people, but slightly off
	d.HeadScale = rng:NextNumber(1, 1.35)
	d.HeightScale = rng:NextNumber(0.9, 1.1)
	d.WidthScale = rng:NextNumber(0.85, 1.2)
	d.DepthScale = rng:NextNumber(0.9, 1.2)
	d.BodyTypeScale = rng:NextNumber(0, 0.3)
	d.ProportionScale = rng:NextNumber(0, 0.6)
	return d, skin, traits
end

-- how likely a walk-in shows each colour, per trait kind (the Camera picks achievable daily tasks from this)
function Weirdos.traitOdds(): { [string]: { [string]: number } }
	local odds = { hair = {}, top = {}, bottom = {} }
	for kind, list in { hair = HAIR, top = SHIRTS, bottom = PANTS } do
		local share = (if kind == "hair" then HAIR_CHANCE else 1) / #list
		for _, it in list do
			local c = it[2] :: string
			odds[kind][c] = (odds[kind][c] or 0) + share
		end
	end
	return odds
end

-- the classic-shaped head with a weird face, laid over the (hidden) default head
local function face(model: Model, rng: Random, skin: Color3)
	local head = model:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	head.Transparency = 1
	for _, d in head:GetChildren() do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	local p = Instance.new("Part")
	p.Name = "FaceHead"
	p.Size = head.Size
	p.Color = skin
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = pick(rng, HEADS)
	mesh.Parent = p
	local decal = Instance.new("Decal")
	decal.Name = "face"
	decal.Face = Enum.NormalId.Front
	decal.Texture = "rbxassetid://" .. pick(rng, FACES)
	decal.Parent = p
	p.CFrame = head.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = head, p
	w.Parent = p
	p.Parent = model
end

-- Walking like people: models built from a HumanoidDescription have no Animate script, so they'd glide. Each
-- customer gets Roblox's standard R15 idle + walk animations on its Animator (played from the server, so every
-- client sees them), switched by the Humanoid's Running speed; the walk is sped up / slowed to match the feet.
local ANIM = {
	idle = "rbxassetid://507766666",
	idle2 = "rbxassetid://507766951",
	walk = "rbxassetid://507777826",
}
local DEFAULT_WALK = 14.5 -- studs/s the stock walk animation is made for

function Weirdos.animate(m: Model)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local function load(id: string, prio: Enum.AnimationPriority): AnimationTrack?
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		if not ok then
			return nil
		end
		track.Priority = prio
		track.Looped = true
		return track
	end
	local idle = load(if math.random() < 0.5 then ANIM.idle else ANIM.idle2, Enum.AnimationPriority.Idle)
	local walk = load(ANIM.walk, Enum.AnimationPriority.Movement)
	if idle then
		idle:Play(0.2)
	end
	hum.Running:Connect(function(speed: number)
		if not walk then
			return
		end
		if speed > 0.5 then
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
			walk:AdjustSpeed(speed / DEFAULT_WALK)
		elseif walk.IsPlaying then
			walk:Stop(0.25)
		end
	end)
end

-- a brand-new customer, posed at the origin, not parented
function Weirdos.make(rng: Random): Model
	local desc, skin, traits = Weirdos.description(rng)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		-- an item failed to load: same person, no accessories or clothes
		warn("[Weirdos] avatar load failed, plain fallback: " .. tostring(model))
		desc.HairAccessory, desc.FaceAccessory, desc.HatAccessory = "", "", ""
		desc.Shirt, desc.Pants = 0, 0
		traits = {}
		local ok2, m2 = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok2 then
			-- the avatar service itself is down: a bare default body so customers keep coming
			desc.Head, desc.Torso, desc.LeftArm, desc.RightArm, desc.LeftLeg, desc.RightLeg = 0, 0, 0, 0, 0, 0
			m2 = Players:CreateHumanoidModelFromDescription(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end
		model = m2
	end
	local m = model :: Model
	m.Name = "Customer"
	m:SetAttribute("Hair", traits.hair)
	m:SetAttribute("Top", traits.top)
	m:SetAttribute("Bottom", traits.bottom)
	face(m, rng, skin)
	return m
end

return Weirdos
