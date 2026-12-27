--!strict
-- AlienAvatar: every player is an alien employee, dressed from their saved look (Looks). The
-- head is the classic Roblox alien head (ServerStorage.AvatarParts.AlienHead: a SpecialMesh with the
-- original texture) tinted to the skin colour through the mesh's VertexColor, so the eyes and shading
-- stay. Skin colour default = crew colour. The body is the plain Roblox body coloured by BodyColors:
-- arms = skin, torso = polo (with a name tag), legs = pants. The head has a glow light that flares
-- when they chat, an optional paper face mask taped on (drawn preset or their own painting) or a prop
-- disguise, and an optional hat.
-- Player clothes and accessories are stripped so the crew look alike (customers stay human).
-- Prop disguises come from ServerStorage.AvatarParts.Disguises/<n>/*; each part has an "Offset"
-- CFrame attribute relative to the character's Head.
-- Remote "DisguiseLab" (lobby only): client sends { look = {...} }; the server validates and re-dresses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Looks = require(ReplicatedStorage.Shared.Looks)
local Mode = require(ReplicatedStorage.Shared.logic.Mode)
local LookService = require(script.Parent.Looks)

local parts = ServerStorage:WaitForChild("AvatarParts")
local disguises = parts:WaitForChild("Disguises")
local alienHead = parts:WaitForChild("AlienHead") :: BasePart

local PAPER = Color3.fromRGB(240, 232, 214)
local TAPE = Color3.fromRGB(226, 196, 140)
local CHIN_Y = -0.65 -- the alien head's chin, relative to the character's Head centre (sits on the neck)
local PROP_HEAD_Y = 0.6 -- where the head was when the prop disguises' Offsets were authored
local HEAD_H = alienHead.Size.Y
local HEAD_TEX = Vector3.new(0.52, 0.8, 0.54) -- the head texture's average colour (RGB 0..1)

-- VertexColor that turns the green texture into `c` (it multiplies the texture; >1 brightens)
local function tint(c: Color3): Vector3
	return Vector3.new(c.R / HEAD_TEX.X, c.G / HEAD_TEX.Y, c.B / HEAD_TEX.Z)
end

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local remote = remotes:FindFirstChild("Customize") :: RemoteEvent?
if not remote then
	local r = Instance.new("RemoteEvent")
	r.Name = "Customize"
	r.Parent = remotes
	remote = r
end
local Customize = remote :: RemoteEvent

-- crew slots: first free slot 1–4, kept for the whole session
local slotOf: { [Player]: number } = {}
local function assignSlot(plr: Player): number
	if slotOf[plr] then
		return slotOf[plr]
	end
	local used = {}
	for _, s in slotOf do
		used[s] = true
	end
	local slot = (#Players:GetPlayers() - 1) % 4 + 1 -- more than 4 players: wrap around
	for s = 1, 4 do
		if not used[s] then
			slot = s
			break
		end
	end
	slotOf[plr] = slot
	plr:SetAttribute("CrewSlot", slot)
	return slot
end

local function cosmetic(p: BasePart, anchor: BasePart, cf: CFrame, char: Model, shadow: boolean?): BasePart
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = shadow == true
	p.CFrame = cf
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = anchor, p
	w.Parent = p
	p:SetAttribute("AlienCosmetic", true)
	p.Parent = char
	return p
end

local function newPart(name: string, size: Vector3, color: Color3, shape: string?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "ball" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	return p
end

-- the paper mask: drawn shapes or the player's painting on a SurfaceGui, one strip of tape on top
local function paperMask(char: Model, head: BasePart, centre: CFrame, s: number, look: Looks.Look)
	local paper = newPart("PaperMask", Vector3.new(1.7, 2.25, 0.04) * s, PAPER)
	-- measured from a side view of the head mesh (size-1 head, studs from the head part's centre): the eyes
	-- reach z -1.19 and the long chin hangs down to y -1.56. So the sheet is tall enough to cover the chin,
	-- hangs lower (centre y -0.45), and sits at z -1.32, just in front of the face. All scaled with the head.
	local front = 1.32 * s
	cosmetic(paper, head, centre * CFrame.new(0, -0.45 * s, -front), char)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 90
	gui.LightInfluence = 1
	local canvas = Instance.new("Frame")
	canvas.Size = UDim2.fromScale(1, 1)
	canvas.BackgroundTransparency = 1
	canvas.Parent = gui
	Looks.drawFace(canvas, look)
	gui.Parent = paper
	local tape = newPart("Tape", Vector3.new(0.5, 0.2, 0.05) * s, TAPE)
	cosmetic(tape, head, centre * CFrame.new(0, 0.6 * s, -front - 0.03) * CFrame.Angles(0, 0, math.rad(4)), char)
end

local function propMask(char: Model, head: BasePart, centre: CFrame, s: number, folder: Instance)
	for _, src in folder:GetChildren() do
		if src:IsA("BasePart") then
			local p = src:Clone()
			local off = src:GetAttribute("Offset")
			local o = if typeof(off) == "CFrame" then off else CFrame.new()
			-- offsets were made for a size-1 head centred at PROP_HEAD_Y: scale them about the head centre
			local rel = o.Position - Vector3.new(0, PROP_HEAD_Y, 0)
			p.Size = src.Size * s
			cosmetic(p, head, centre * CFrame.new(rel * s) * o.Rotation, char)
		end
	end
end

local function hat(char: Model, head: BasePart, centre: CFrame, s: number, which: string)
	local top = centre * CFrame.new(0, HEAD_H / 2 * s, 0)
	if which == "Cap" then
		cosmetic(
			newPart("Hat", Vector3.new(2.05, 1.1, 2.1) * s, Color3.fromRGB(200, 40, 40), "ball", Enum.Material.Fabric),
			head,
			top * CFrame.new(0, -0.18 * s, 0),
			char
		)
		cosmetic(
			newPart("Brim", Vector3.new(1.3, 0.08, 1.0) * s, Color3.fromRGB(200, 40, 40), nil, Enum.Material.Fabric),
			head,
			top * CFrame.new(0, -0.5 * s, -1.05 * s) * CFrame.Angles(math.rad(-8), 0, 0),
			char
		)
	elseif which == "Hard Hat" then
		cosmetic(
			newPart("Hat", Vector3.new(2.15, 1.25, 2.2) * s, Color3.fromRGB(250, 200, 30), "ball"),
			head,
			top * CFrame.new(0, -0.2 * s, 0),
			char
		)
		cosmetic(
			newPart("Brim", Vector3.new(0.1, 2.6, 2.6) * s, Color3.fromRGB(250, 200, 30), "cyl"),
			head,
			top * CFrame.new(0, -0.55 * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
			char
		)
	elseif which == "Bunny Ears" then
		for _, side in { -1, 1 } do
			cosmetic(
				newPart(
					"Ear",
					Vector3.new(0.4, 1.7, 0.22) * s,
					Color3.fromRGB(250, 250, 250),
					"ball",
					Enum.Material.Fabric
				),
				head,
				top * CFrame.new(side * 0.42 * s, 0.55 * s, 0) * CFrame.Angles(0, 0, math.rad(-side * 14)),
				char
			)
			cosmetic(
				newPart(
					"EarInside",
					Vector3.new(0.22, 1.3, 0.1) * s,
					Color3.fromRGB(250, 160, 190),
					"ball",
					Enum.Material.Fabric
				),
				head,
				top * CFrame.new(side * 0.42 * s, 0.55 * s, -0.07 * s) * CFrame.Angles(0, 0, math.rad(-side * 14)),
				char
			)
		end
	elseif which == "Beanie" then
		cosmetic(
			newPart("Hat", Vector3.new(2.1, 1.3, 2.15) * s, Color3.fromRGB(60, 110, 190), "ball", Enum.Material.Fabric),
			head,
			top * CFrame.new(0, -0.22 * s, 0),
			char
		)
		cosmetic(
			newPart(
				"Pompom",
				Vector3.new(0.5, 0.5, 0.5) * s,
				Color3.fromRGB(245, 245, 245),
				"ball",
				Enum.Material.Fabric
			),
			head,
			top * CFrame.new(0, 0.42 * s, 0),
			char
		)
	end
end

-- plain body: Roblox body parts coloured by BodyColors (part.Color alone doesn't show on avatar meshes)
local function plainBody(char: Model, skin: Color3, mat: Enum.Material, shirt: Color3, pants: Color3)
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "Head" then
			p.Transparency = 0
			p.Material = if p.Name:find("Arm") or p.Name:find("Hand") then mat else Enum.Material.Plastic
		end
	end
	local bc = Instance.new("BodyColors")
	bc.HeadColor3 = skin
	bc.LeftArmColor3, bc.RightArmColor3 = skin, skin
	bc.TorsoColor3 = shirt
	bc.LeftLegColor3, bc.RightLegColor3 = pants, pants
	bc.Parent = char
end

-- name tag on the polo's left chest
local function nameTag(char: Model, torso: BasePart, plr: Player)
	local s = torso.Size
	local tag = newPart("NameTag", Vector3.new(0.78, 0.24, 0.02), Color3.fromRGB(250, 250, 248))
	cosmetic(tag, torso, torso.CFrame * CFrame.new(s.X * 0.22, s.Y * 0.24, -s.Z / 2 - 0.012), char)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 140
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(0.94, 0.9)
	l.Position = UDim2.fromScale(0.03, 0.05)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.PermanentMarker
	l.TextColor3 = Color3.fromRGB(30, 30, 40)
	l.Text = string.upper(plr.DisplayName):sub(1, 16) -- full name; TextScaled shrinks long ones
	l.Parent = gui
	gui.Parent = tag
end

local function dress(plr: Player, char: Model)
	local head = char:WaitForChild("Head", 10) :: BasePart?
	if not head or not char.Parent then
		return
	end
	for _, d in char:GetDescendants() do
		if d:IsA("Accessory") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") then
			d:Destroy()
		elseif d:IsA("Decal") and d.Parent == head then
			d:Destroy() -- the face
		elseif d:IsA("BasePart") and d:GetAttribute("AlienCosmetic") then
			d:Destroy()
		end
	end
	local look = LookService.get(plr)
	local skin, mat = Looks.skinOf(look, assignSlot(plr))
	local shirt = Looks.Shirts[look.shirt].color :: Color3
	local shorts = Looks.Shorts[look.shorts].color :: Color3
	plainBody(char, skin, mat, shirt, shorts)
	head.Transparency = 1

	local s = look.head
	-- grow the head upward so its chin stays on the neck
	local centre = head.CFrame * CFrame.new(0, CHIN_Y + HEAD_H / 2 * s, -0.05)
	local mask = Looks.Masks[look.mask]
	local prop = if mask.prop then disguises:FindFirstChild(mask.prop) else nil
	if not (prop and prop:GetAttribute("HideHead")) then
		local h = alienHead:Clone()
		h.Size = alienHead.Size * s
		h.Material = mat
		local mesh = h:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale *= s
			mesh.VertexColor = tint(skin)
		end
		cosmetic(h, head, centre, char, true)
		local glow = Instance.new("PointLight")
		glow.Name = "Glow"
		glow.Color = Looks.Glows[look.glow].color :: Color3
		glow.Brightness = 0.6
		glow.Range = 7
		glow.Parent = h
	end
	if prop then
		propMask(char, head, centre, s, prop)
	elseif mask.hall then
		-- Halloween 3D mask (server/events/halloween/HalloweenMasks); falls back to a paper mask if the event is removed
		local ok, built = pcall(function()
			return require(script.Parent.Parent.events.halloween.HalloweenMasks).build(mask.hall)
		end)
		if ok and built then
			for _, p in built :: { BasePart } do
				local rel = p.CFrame
				p.Size = p.Size * s
				cosmetic(p, head, centre * CFrame.new(rel.Position * s) * rel.Rotation, char)
				p.Name = "HalloweenMask"
			end
		else
			paperMask(char, head, centre, s, look)
		end
	elseif not mask.none then
		paperMask(char, head, centre, s, look)
	end
	local hatName = Looks.Hats[look.hat].name
	if hatName ~= "None" and not (prop and prop:GetAttribute("HideHead")) then
		hat(char, head, centre, s, hatName)
	end
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	if torso then
		nameTag(char, torso, plr)
	end
end

-- the head glows brighter while its alien is talking (chat)
local function flare(plr: Player)
	local char = plr.Character
	local light = char and char:FindFirstChild("Glow", true) :: PointLight?
	if light then
		light.Brightness = 3
		TweenService:Create(light, TweenInfo.new(1.6), { Brightness = 0.6 }):Play()
	end
end

-- StarterPlayer.LoadCharacterAppearance is off, so every alien spawns on the same plain blocky
-- body (player avatar meshes carry baked colours that would fight the skin and uniform colours)
local function onPlayer(plr: Player)
	assignSlot(plr)
	plr.CharacterAdded:Connect(function(char)
		task.defer(dress, plr, char)
	end)
	if plr.Character then
		task.spawn(dress, plr, plr.Character)
	end
	plr.Chatted:Connect(function()
		flare(plr)
	end)
end

-- a look loaded from the DataStore or edited in the lab: re-dress the current character
LookService.Changed:Connect(function(plr: Player, look: any)
	Customize:FireClient(plr, { look = look }) -- the lab menu starts from the saved look
	local char = plr.Character
	if char and char.Parent then
		dress(plr, char)
	end
end)

local lastEdit: { [Player]: number } = {}
Customize.OnServerEvent:Connect(function(plr: Player, msg: any)
	if not Mode.isLobby() or type(msg) ~= "table" then
		return -- looks are made in the lobby only main menu
	end
	if msg.revert == true then
		-- leaving the lab: take the try-on off, back to the saved look
		LookService.clearPreview(plr)
		local char = plr.Character
		if char and char.Parent then
			dress(plr, char)
		end
		return
	end
	if type(msg.look) ~= "table" then
		return
	end
	local now = os.clock()
	if now - (lastEdit[plr] or 0) < 0.12 then
		return
	end
	lastEdit[plr] = now
	if msg.preview == true then
		-- a locked mask / skin: look at it on the character, but nothing is saved or worn for real
		LookService.preview(plr, msg.look)
		local char = plr.Character
		if char and char.Parent then
			dress(plr, char)
		end
	else
		LookService.set(plr, msg.look)
	end
end)

Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(plr)
	slotOf[plr] = nil
	lastEdit[plr] = nil
end)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end

return nil
