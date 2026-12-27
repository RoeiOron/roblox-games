--!strict
-- Builds and clears a battle on screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.settings)
local Maps = require(ReplicatedStorage.Shared.maps)

local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MapDrawing = require(script.Parent.Parent.map.MapDrawing)
local MyProfile = require(script.Parent.Parent.menu.MyProfile)
local MenuFrame = require(script.Parent.Parent.menu.MenuFrame)
local WaitingPopups = require(script.Parent.Parent.menu.WaitingPopups)
local Pages = require(script.Parent.Parent.menu.Pages)
local PackOpening = require(script.Parent.Parent.menu.PackOpening)
local WorldMap = require(script.Parent.Parent.map.WorldMap)
local MenuRefresh = require(script.Parent.Parent.menu.MenuRefresh)
local BattleHud = require(script.Parent.BattleHud)
local ResultScreen = require(script.Parent.ResultScreen)
local BattleState = require(script.Parent.BattleState)
local Bases = require(script.Parent.Bases)
local Selection = require(script.Parent.Selection)
local BattleCamera = require(script.Parent.BattleCamera)
local ArmyColors = require(script.Parent.ArmyColors)

local BattleView = {}

local function cleanup()
	Selection.clearSelection()
	BattleState.inputMode = "none"
	BattleState.activeInput = nil
	if BattleState.current then
		BattleState.current.folder:Destroy()
		BattleState.current = nil
	end
	BattleHud.hud.Visible = false
	ResultScreen.result.Visible = false
	for _, c in BattleHud.bar:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
end

function BattleView.showMenu()
	cleanup()
	MenuFrame.menu.Visible = true
	WaitingPopups.queue.Visible = false
	if WorldMap.overview then
		WorldMap.overview.folder.Parent = workspace
	end
	MenuRefresh.refreshMenu()
	WorldMap.showOverviewCamera()
end

-- ability cast: one small shadow of the general rises out of every base the caster holds and fades
UI.castFx = function(s: number)
	if not BattleState.current or not BattleState.current.slots[s] or not UI.Art.ready() then
		return
	end
	if s == BattleState.current.you then
		UI.sfx("ability")
		UI.Tut.ability()
	end
	local cid = BattleState.current.slots[s].char
	if not cid or cid == "" or not Config.Art.cells[cid .. "_sil"] then
		return
	end
	local col = Bases.slotColor(s):Lerp(Theme.BLACK, 0.25)
	for _, reg in BattleState.current.regions do
		if reg.owner == s then
			-- tall billboard on the base; the icon slides up inside it (screen-up whatever the camera)
			local a = MapDrawing.mkPart(
				"Part",
				{
					Size = Vector3.new(0.1, 0.1, 0.1),
					Transparency = 1,
					CFrame = CFrame.new(reg.x, Config.MapY + 0.6, reg.z),
					Parent = BattleState.current.folder,
				}
			)
			local bb = Widgets.new(
				"BillboardGui",
				{
					Size = UDim2.fromOffset(34, 90),
					SizeOffset = Vector2.new(0, 0.5),
					AlwaysOnTop = true,
					LightInfluence = 0,
					Adornee = a,
					Parent = a,
				}
			)
			local img = UI.Art.cell(bb, cid .. "_sil", col)
			if img then
				img.Size = UDim2.fromOffset(34, 34)
				img.AnchorPoint = Vector2.new(0.5, 1)
				img.Position = UDim2.new(0.5, 0, 1, 0)
				TweenService:Create(
					img,
					TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = UDim2.new(0.5, 0, 0, 34) }
				):Play()
				TweenService:Create(
					img,
					TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ ImageTransparency = 1 }
				):Play()
				local ic = Config.AbilityIcon[cid]
				if ic then -- the ability's own icon as a small badge on the shadow (bomb, snowflake...)
					local em = Widgets.new(
						"TextLabel",
						{
							Text = ic,
							TextScaled = true,
							BackgroundTransparency = 1,
							Size = UDim2.fromScale(0.6, 0.6),
							Position = UDim2.fromScale(1, 1),
							AnchorPoint = Vector2.new(0.6, 0.6),
							ZIndex = 2,
							Parent = img,
						}
					)
					TweenService:Create(
						em,
						TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{ TextTransparency = 1 }
					):Play()
				end
			end
			task.delay(1.05, function()
				a:Destroy()
			end)
		end
	end
end

function BattleView.buildMatch(data: any)
	cleanup()
	MenuFrame.menu.Visible = false
	PackOpening.packPop.Visible = false
	if WorldMap.overview then
		WorldMap.overview.folder.Parent = nil
	end
	local map = Maps.load(data.mapId)
	local folder = Instance.new("Folder")
	folder.Name = "LocalMap"
	local Y = Config.MapY
	UI.hlId, UI.fingerShown = nil, false
	BattleState.current = {
		folder = folder,
		map = map,
		you = data.you,
		mode = data.mode,
		level = data.level,
		teams = data.teams,
		slots = data.slots,
		regions = {},
		squads = {},
		colors = ArmyColors.assignColors(data),
		emblems = ArmyColors.assignEmblems(data),
		cd = 0,
		segs = {},
		floats = {},
		floatNext = 1,
	}

	-- camera zooms on this level's region; the land around it is drawn faded
	MapDrawing.drawSurroundings(
		map,
		Y,
		folder,
		Theme.BATTLE_BG,
		{
			mapId = data.mapId,
			level = data.level or 1,
			mine = MyProfile.colorById(data.slots[data.you].color or MyProfile.profile.Color),
			ctx = Theme.BATTLE_CTX,
		}
	)
	BattleState.current.bounds = nil
	Theme.VIS = 1
	for i, r in map.regions do
		local reg = {
			x = r.x,
			z = r.z,
			polys = r.p,
			owner = -1,
			troops = -1,
			bucket = Bases.BUCKETS,
			fill = {},
			baseParts = {},
			shape = "",
		}
		for _, sp in data.specials or {} do
			if sp[1] == i then
				reg.special = sp[2]
			end -- a special building on this base (keeps it when captured)
		end
		for k, p in r.p do
			MapDrawing.drawPoly(p, r.t[k], Y, Theme.BATTLE_NEUTRAL, folder, reg.fill)
			MapDrawing.drawOutline(p, Y + 0.11, 0.2, Theme.BORDER, folder)
		end
		reg.ring = MapDrawing.mkPart(
			"Part",
			{
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.12, 5.2 * Theme.VIS, 5.2 * Theme.VIS),
				CFrame = CFrame.new(r.x, Y + 0.13, r.z) * Bases.UP90,
				Color = Theme.WHITE,
				Material = Enum.Material.Neon,
				Transparency = 1,
				Parent = folder,
			}
		)
		reg.anchor = MapDrawing.mkPart(
			"Part",
			{
				Size = Vector3.new(0.1, 0.1, 0.1),
				Transparency = 1,
				CFrame = CFrame.new(r.x, Y + 0.3, r.z + 2.9 * Theme.VIS),
				Parent = folder,
			}
		)
		reg.bb = Widgets.new("BillboardGui", {
			Size = UDim2.new(5.4 * Theme.VIS, 0, 2.5 * Theme.VIS, 0), -- in studs: numbers keep their size next to the bases on every screen
			AlwaysOnTop = true,
			LightInfluence = 0,
			Adornee = reg.anchor,
			Parent = reg.anchor,
		})
		reg.bbSize = reg.bb.Size
		reg.label = Widgets.label(
			{
				Text = "",
				Size = UDim2.fromScale(1, 1),
				Font = Enum.Font.GothamBlack,
				TextColor3 = Theme.BLACK,
				Parent = reg.bb,
			},
			nil
		)
		BattleState.current.regions[i] = reg
	end

	-- pools: unit dots, floating numbers, drag lines, target highlight
	BattleState.current.dots, BattleState.current.dotKey = {}, {}
	for i = 1, Bases.DOT_MAX do
		-- flat discs (thin cylinders seen from above) unit dots
		BattleState.current.dots[i] = MapDrawing.mkPart(
			"Part",
			{
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.06, 0.75, 0.75),
				CFrame = Bases.HIDDEN,
				Color = Theme.BLACK,
				Parent = folder,
			}
		)
	end
	-- shaped troops (Dasher, Bumblebot, Rockhead, Ghostie): flat invisible plates showing a tinted decal
	BattleState.current.shapes, BattleState.current.shapeKey = {}, {}
	for i = 1, 400 do
		local sp = MapDrawing.mkPart(
			"Part",
			{ Size = Vector3.new(0.9, 0.05, 0.9), Transparency = 1, CFrame = Bases.HIDDEN, Parent = folder }
		)
		BattleState.current.shapes[i] =
			{ part = sp, decal = Widgets.new("Decal", { Face = Enum.NormalId.Top, Parent = sp }) }
	end
	-- watchtower cannon shots: short dark tracers
	BattleState.current.tracers, BattleState.current.tracerNext = {}, 1
	for i = 1, 8 do
		BattleState.current.tracers[i] = {
			part = MapDrawing.mkPart(
				"Part",
				{
					Size = Vector3.new(0.18, 0.05, 1),
					Color = Color3.fromRGB(45, 50, 65),
					Material = Enum.Material.SmoothPlastic,
					CFrame = Bases.HIDDEN,
					Parent = folder,
				}
			),
			t = 99,
		}
	end
	for i = 1, Bases.FLOAT_MAX do
		local a = MapDrawing.mkPart(
			"Part",
			{ Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1, CFrame = Bases.HIDDEN, Parent = folder }
		)
		local bb = Widgets.new(
			"BillboardGui",
			{ Size = UDim2.fromOffset(80, 26), AlwaysOnTop = true, LightInfluence = 0, Adornee = a, Parent = a }
		)
		local fl = Widgets.label(
			{ Text = "", Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, Parent = bb },
			Theme.WHITE
		); -- thin white outline, no dark smudge
		(fl:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 1.5
		bb.Enabled = false
		BattleState.current.floats[i] =
			{ anchor = a, bb = bb, label = fl, stroke = fl:FindFirstChildOfClass("UIStroke"), t = 99 }
	end
	BattleState.current.arrows = {}
	for i = 1, #BattleState.current.regions do
		BattleState.current.arrows[i] = MapDrawing.mkPart(
			"Part",
			{
				Size = Vector3.new(1.3, 0.1, 1),
				CFrame = Bases.HIDDEN,
				Color = Theme.WHITE,
				Transparency = 0.4,
				Parent = folder,
			}
		)
	end
	-- arrowheads: a flat triangle built at the origin (apex toward -Z); offsets reused every frame
	BattleState.current.heads = {}
	for i = 1, #BattleState.current.regions do
		local tri = {}
		MapDrawing.drawTri(
			Vector3.new(0, 0, -Bases.HEAD_LEN * Theme.VIS),
			Vector3.new(-Bases.HEAD_W * Theme.VIS, 0, 0),
			Vector3.new(Bases.HEAD_W * Theme.VIS, 0, 0),
			Bases.ARROW,
			folder,
			tri
		)
		local hd = {}
		for _, w in tri do
			w.Transparency = 0 -- solid: overlapping see-through pieces showed darker seams
			w.Color = Bases.ARROW:Lerp(Theme.WHITE, 0.3)
			hd[#hd + 1] = { part = w, off = w.CFrame }
			w.CFrame = Bases.HIDDEN
		end
		BattleState.current.heads[i] = hd
	end
	BattleState.current.target = MapDrawing.mkPart(
		"Part",
		{
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.1, 6.5 * Theme.VIS, 6.5 * Theme.VIS),
			CFrame = Bases.HIDDEN,
			Color = Theme.WHITE,
			Transparency = 0.5,
			Parent = folder,
		}
	)
	-- soft circle around the finger while dragging: shows the reach you have for picking a target
	BattleState.current.finger = MapDrawing.mkPart(
		"Part",
		{
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.08, 4, 4),
			CFrame = Bases.HIDDEN,
			Color = Theme.WHITE,
			Transparency = 0.72,
			Parent = folder,
		}
	)
	folder.Parent = workspace

	for s = 0, #data.slots do
		BattleState.current.segs[s] = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromScale(0, 1),
				BackgroundColor3 = if s == 0 then Color3.fromRGB(190, 194, 202) else Bases.slotColor(s),
				BorderSizePixel = 0,
				BackgroundTransparency = 1,
				LayoutOrder = if s == data.you then 0 elseif s == 0 then 99 else s,
				Parent = BattleHud.bar,
			}
		)
	end
	for _, a in BattleState.current.arrows do
		a.Color = Bases.ARROW:Lerp(Theme.WHITE, 0.3)
		a.Transparency = 0
	end -- same solid colour as the heads, no seams

	local c = Config.Character(data.slots[data.you].char)
	BattleHud.abilityBtn.Visible = c ~= nil
	BattleHud.abilityName.Visible = c ~= nil
	if c then
		BattleHud.abilityBtn.BackgroundColor3 = c.color
		BattleHud.abilityStroke.Color = Config.Rarity[c.rarity]
		local oldPortrait = BattleHud.abilityBtn:FindFirstChild("HeroPortrait")
		if oldPortrait then
			oldPortrait:Destroy()
		end
		local portrait = Pages.heroViewport(c, BattleHud.abilityBtn)
		if portrait then
			(portrait :: CanvasGroup).ZIndex = 0
		end
		BattleHud.abilityFace.Text = if portrait then "" else string.sub(c.id, 1, 1)
		BattleHud.abilityName.Text = c.ability
		BattleHud.abilityTotal = c.cooldown
	end
	-- short description of your ability, to the right of the button (kept narrow so it fits an upright phone)
	if not UI.abilityDesc then
		UI.abilityDesc = Widgets.label(
			{
				Text = "",
				Size = UDim2.fromOffset(128, 44),
				Position = UDim2.new(0.5, 58, 1, -88),
				AnchorPoint = Vector2.new(0, 0.5),
				TextScaled = true,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
				TextColor3 = Theme.DARK,
				Parent = BattleHud.hud,
			},
			nil
		)
		Widgets.new("UITextSizeConstraint", { MaxTextSize = 14, Parent = UI.abilityDesc })
	end
	UI.abilityDesc.Visible = c ~= nil
	UI.abilityDesc.Text = if c then c.abilityDesc else ""
	BattleHud.levelLbl.Text = if data.mode == "SOLO"
		then ("LEVEL " .. tostring(data.level))
		elseif data.mode == "FFA" then "FREE FOR ALL"
		else "TEAMS 3v3"
	BattleHud.hint.Visible = data.mode == "SOLO" and (data.level or 1) <= 2

	ResultScreen.result.Visible = false
	BattleHud.hud.Visible = true
	BattleCamera.fitBattleCamera()
	UI.Tut.matchStart(data)
end

return BattleView
