--!strict
-- LobbyBuilder: placeholder lobby — plaza, title sign, Quick Match bus pad, Solo pad.
-- Idempotent (reuses Workspace.Lobby). Keep part names if you replace the art.

local Workspace = game:GetService("Workspace")

local LobbyBuilder = {}

export type Pad = { zone: BasePart, label: TextLabel }
export type Lobby = { bus: Pad, solo: Pad }

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function billboard(parent: BasePart, offsetY: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "PadGui"
	gui.Size = UDim2.fromScale(14, 3)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 150
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.2
	l.Parent = gui
	gui.Parent = parent
	return l
end

local function signText(p: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +Z, facing the spawn
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.fromRGB(90, 255, 110)
	l.Text = text
	l.Parent = gui
	gui.Parent = p
end

local function build(f: Folder)
	part(
		{
			Name = "Plaza",
			Size = Vector3.new(120, 1, 80),
			Position = Vector3.new(0, -0.5, 0),
			Color = Color3.fromRGB(60, 62, 70),
			Material = Enum.Material.Concrete,
		},
		f
	)
	local sign = part(
		{
			Name = "TitleSign",
			Size = Vector3.new(50, 10, 1),
			Position = Vector3.new(0, 9, -30),
			Color = Color3.fromRGB(25, 30, 35),
		},
		f
	)
	signText(sign, "👽 UNDERCOVER ALIENS GAS STATION ⛽")

	-- Quick Match bus (decor + zone)
	part(
		{
			Name = "BusBody",
			Size = Vector3.new(22, 9, 9),
			Position = Vector3.new(36, 4.5, -10),
			Color = Color3.fromRGB(245, 200, 40),
			CanCollide = true,
		},
		f
	)
	local busZone = part({
		Name = "BusZone",
		Size = Vector3.new(16, 8, 10),
		Position = Vector3.new(36, 4, 2),
		Color = Color3.fromRGB(245, 200, 40),
		Transparency = 0.75,
		CanCollide = false,
		Material = Enum.Material.Neon,
	}, f)
	billboard(busZone, 7).Text = "QUICK MATCH"

	-- Solo / party start pad
	local soloZone = part({
		Name = "SoloZone",
		Size = Vector3.new(12, 8, 12),
		Position = Vector3.new(-36, 4, 2),
		Color = Color3.fromRGB(90, 255, 110),
		Transparency = 0.75,
		CanCollide = false,
		Material = Enum.Material.Neon,
	}, f)
	billboard(soloZone, 7).Text = "SOLO / PARTY START"

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.Position = Vector3.new(0, 0.2, 20)
	spawn.Duration = 0
	spawn.Parent = f
end

function LobbyBuilder.build(): Lobby
	local f = Workspace:FindFirstChild("Lobby") :: Folder?
	if not f then
		local nf = Instance.new("Folder")
		nf.Name = "Lobby"
		build(nf)
		nf.Parent = Workspace
		f = nf
	end
	assert(f)
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpawnLocation") and d.Name ~= "LobbySpawn" then
			d.Enabled = false
		end
	end
	local function pad(name: string): Pad
		local zone = f:WaitForChild(name) :: BasePart
		local gui = zone:WaitForChild("PadGui")
		return { zone = zone, label = gui:WaitForChild("Label") :: TextLabel }
	end
	return { bus = pad("BusZone"), solo = pad("SoloZone") }
end

return LobbyBuilder
