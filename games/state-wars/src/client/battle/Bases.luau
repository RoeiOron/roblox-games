--!strict
-- Draws bases and colours the land around them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MapDrawing = require(script.Parent.Parent.map.MapDrawing)
local BattleState = require(script.Parent.BattleState)

local Bases = {}

Bases.DOT_MAX = 700
Bases.ARROW = Color3.fromRGB(150, 90, 230)
Bases.HEAD_LEN, Bases.HEAD_W = 2.2, 1.5
Bases.FLOAT_MAX = 30
Bases.HIDDEN = CFrame.new(0, 20000, 0) -- above (behind) the top-down camera, never on screen
Bases.UP90 = CFrame.Angles(0, 0, math.rad(90))

function Bases.slotColor(slot: number): Color3
	if slot == 0 or not BattleState.current then
		return Theme.BATTLE_NEUTRAL
	end
	return BattleState.current.colors[slot] or Theme.NEUTRAL_FILL
end
-- state fill: the more troops in the base, the darker the state (bucket 0..BUCKETS)
Bases.BUCKETS = 8
local function fillColor(slot: number, bucket: number): Color3
	if slot == 0 then
		return Theme.BATTLE_NEUTRAL
	end
	local t = bucket / Bases.BUCKETS
	if t <= 0.75 then
		return Bases.slotColor(slot):Lerp(Theme.WHITE, 0.32 * (1 - t / 0.75))
	end
	return Bases.slotColor(slot):Lerp(Theme.BLACK, (t - 0.75) / 0.25 * 0.25)
end
function Bases.baseColor(slot: number): Color3
	if slot == 0 then
		return Theme.WHITE
	end
	return Bases.slotColor(slot):Lerp(Theme.BLACK, 0.5)
end

-- bases are drawn as unlit SurfaceGui shapes on an invisible plate: crisp edges, no dark side faces
Bases.BASE_SIZE = 4.2
local function buildBase(shape: string, x: number, z: number, parent: Instance, emblem: string?): { any }
	local BASE_SIZE = Bases.BASE_SIZE * Theme.VIS
	local plate = MapDrawing.mkPart(
		"Part",
		{
			Size = Vector3.new(BASE_SIZE + 0.4, 0.05, BASE_SIZE + 0.4),
			CFrame = CFrame.new(x, Config.MapY + 0.2, z),
			Transparency = 1,
			Parent = parent,
		}
	)
	local sg = Widgets.new(
		"SurfaceGui",
		{
			Face = Enum.NormalId.Top,
			LightInfluence = 0,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 60,
			AlwaysOnTop = false,
			Parent = plate,
		}
	)
	local holder = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromScale(BASE_SIZE / (BASE_SIZE + 0.4), BASE_SIZE / (BASE_SIZE + 0.4)),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundTransparency = 1,
			Parent = sg,
		}
	)
	local out = {}
	local function piece(size: UDim2, rot: number, round: boolean)
		local f = Widgets.new(
			"Frame",
			{
				Size = size,
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				Rotation = rot,
				BorderSizePixel = 0,
				Parent = holder,
			}
		)
		if round then
			Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
		end
		out[#out + 1] = f
	end
	if shape == "Diamond" then
		piece(UDim2.fromScale(0.72, 0.72), 45, false)
	elseif shape == "Square" then
		piece(UDim2.fromScale(0.86, 0.86), 0, false)
	elseif shape == "Hexagon" then
		for i = 0, 2 do
			piece(UDim2.fromScale(0.95, 0.55), 60 * i, false)
		end
	elseif shape == "Triangle" then
		local tri = {}
		MapDrawing.drawTri(
			Vector3.new(x, Config.MapY + 0.2, z - 1.9 * Theme.VIS),
			Vector3.new(x - 1.8 * Theme.VIS, Config.MapY + 0.2, z + 1.2 * Theme.VIS),
			Vector3.new(x + 1.8 * Theme.VIS, Config.MapY + 0.2, z + 1.2 * Theme.VIS),
			Theme.WHITE,
			parent,
			tri
		)
		for _, w in tri do
			out[#out + 1] = w
		end
	else
		piece(UDim2.fromScale(1, 1), 0, true)
	end
	if emblem and Config.Art.cells[emblem .. "_sil"] and UI.Art.ready() then -- every base shows its owner's base-type shadow icon
		local ic = UI.Art.cell(holder, emblem .. "_sil", Theme.WHITE, 3)
		if ic then
			ic.Size = UDim2.fromScale(0.66, 0.66)
			ic.Position = UDim2.fromScale(0.5, 0.5)
			ic.AnchorPoint = Widgets.CENTER
			ic.Rotation = 90 -- top-face gui is turned 90 deg to the camera
			ic.ImageTransparency = 0.1
		end
	elseif emblem and #emblem <= 3 then -- fallback glyph (team games)
		-- symbol glyphs draw at ~half the font size and TextSize caps at 100, so scale the label up instead
		local em = Widgets.new(
			"TextLabel",
			{
				Text = emblem,
				Font = Enum.Font.BuilderSansBold,
				TextSize = 100,
				TextColor3 = Theme.WHITE,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1 / 2.6, 1 / 2.6),
				Position = UDim2.fromScale(0.52, 0.5),
				AnchorPoint = Widgets.CENTER,
				Rotation = 90,
				ZIndex = 3,
				Parent = holder,
			}
		) -- top-face gui is turned 90 deg to the camera
		Widgets.new("UIScale", { Scale = 2.6, Parent = em })
	end
	out[#out + 1] = plate -- destroyed with the base; Color on an invisible plate is harmless
	return out
end

function Bases.paintRegion(reg: any)
	local c = fillColor(reg.owner, reg.bucket)
	if UI.hlId and BattleState.current and BattleState.current.regions[UI.hlId] == reg then
		c = c:Lerp(Theme.WHITE, 0.45)
	end -- the country you are aiming at lights up
	for _, p in reg.fill do
		p.Color = c
	end
	local bc = Bases.baseColor(reg.owner)
	for _, p in reg.baseParts do
		if p:IsA("GuiObject") then
			p.BackgroundColor3 = bc
		else
			p.Color = bc
		end
	end
end

function Bases.setBaseShape(reg: any)
	local shape = if reg.owner > 0 and BattleState.current.slots[reg.owner]
		then BattleState.current.slots[reg.owner].shape or "Circle"
		else "Circle"
	local emblem = if reg.owner > 0
			and BattleState.current.slots[reg.owner]
			and BattleState.current.slots[reg.owner].base
		then BattleState.current.slots[reg.owner].base
		elseif reg.owner > 0 and BattleState.current.emblems then BattleState.current.emblems[reg.owner]
		else nil
	if BattleState.current.teams and reg.owner == BattleState.current.you then
		emblem = "★"
	end -- 3v3: a star marks YOUR bases (teammates keep their base icon)
	if reg.special then
		emblem = reg.special
	end -- a special building shows its own icon, grey or captured
	local key = shape .. (emblem or "") .. (if reg.owner > 0 then "+" else "")
	if key == reg.shape then
		return
	end
	reg.shape = key
	for _, p in reg.baseParts or {} do
		p:Destroy()
	end
	reg.baseParts = buildBase(shape, reg.x, reg.z, BattleState.current.folder, emblem)
	if reg.special and reg.owner <= 0 then -- grey base: the building icon is drawn dark so it shows on the white base
		for _, p in reg.baseParts do
			if typeof(p) == "Instance" and p:IsA("BasePart") then
				for _, d in p:GetDescendants() do
					if d:IsA("ImageLabel") then
						d.ImageColor3 = Color3.fromRGB(80, 86, 98)
					end
				end
			end
		end
	end
	-- Watchtower: grey zone that slows enemy troops (radius = Config Watch range)
	if reg.zone then
		reg.zone:Destroy()
		reg.zone = nil
	end
	if emblem == "Watch" and reg.owner > 0 then -- a grey watchtower does nothing until someone takes it
		local d = (Config.Item("Watch") :: any).range * 2
		reg.zone = MapDrawing.mkPart(
			"Part",
			{
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.04, d, d),
				CFrame = CFrame.new(reg.x, Config.MapY + 0.15, reg.z) * Bases.UP90,
				Color = Color3.fromRGB(95, 100, 112),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.6,
				CanQuery = false,
				Parent = BattleState.current.folder,
			}
		)
	end
end

return Bases
