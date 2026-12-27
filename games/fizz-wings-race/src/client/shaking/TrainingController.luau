--!strict
-- Fizz training stations visuals (local to each player): status text (Locked red / Unlocked green) +
-- price (hidden once yours), the CHARACTER curls: while a player stands on an unlocked pad (server
-- attribute Curling) every client bends that character's elbows like a bicep curl, with the bottle
-- they own in hand; each rep jumps the bottle, sprays fizz and shows the game's own +N Fizz popup.
-- Glow + sparkles on the tile you train on. The server (TrainingService) does the earning and the
-- unlocks. Numbers/texts: shared/settings/features/TrainingConfig.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Training = require(ReplicatedStorage.Shared.settings.features.TrainingConfig)
local StateController = require(script.Parent.Parent.state.StateController)
local Config: any = require(ReplicatedStorage.Shared.settings)
local ShakeController = require(script.Parent.ShakeController)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local TrainingController = { Priority = 65 }

type Station = {
	tile: BasePart,
	tier: number,
	crate: Model?,
	base: CFrame?,
	status: TextLabel?,
	price: GuiObject?,
	bubbles: ParticleEmitter?,
	baseRate: number,
	geyser: ParticleEmitter?,
	sparkles: { { emitter: ParticleEmitter, rate: number } },
	glow: PointLight?,
	unlocked: boolean,
}

local stations: { Station } = {}

local function isUnlocked(tier: number): boolean
	local def = Training.Tiers[tier]
	if not def then
		return false
	end
	if def.Price <= 0 then
		return true
	end
	local map = StateController.GetValue("trainUnlocked")
	return type(map) == "table" and (map :: any)["T" .. tier] == true
end

local LABEL_STUDS = Vector2.new(13, 6.8)
local FAR_DISTANCE = 260

local function restyle(info: BillboardGui)
	if info:GetAttribute("Styled") then
		return
	end
	info:SetAttribute("Styled", true)
	info.Size = UDim2.fromScale(LABEL_STUDS.X, LABEL_STUDS.Y)
	info.MaxDistance = FAR_DISTANCE
	info.LightInfluence = 0
	if not info:FindFirstChild("PriceRow") and info:FindFirstChild("Price") then -- (no Price label = the free 1x pad: no price at all) the Studio build already bakes the coin row; this builds it only when missing
		local old = info:FindFirstChild("Price")
		local row = Instance.new("Frame")
		row.Name = "PriceRow"
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromScale(1, 0.32)
		row.Position = UDim2.fromScale(0, 0.68)
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0.015, 0)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = row
		local coin = ShopSkin.coin(ShopUiConfig.Ui)
		coin.LayoutOrder = 1
		coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
		coin.Size = UDim2.fromScale(0.95, 0.95)
		coin.Parent = row
		if old and old:IsA("TextLabel") then
			local digits = string.gsub(old.Text, "^R%$%s*", "")
			old.Text = digits
			old.LayoutOrder = 2
			old.Size = UDim2.fromScale(0.09 * #digits + 0.02, 0.95)
			old.Position = UDim2.fromScale(0, 0)
			old.TextXAlignment = Enum.TextXAlignment.Left
			old.Parent = row
		end
		row.Parent = info
	end
	local function outline()
		-- it was sized once from whatever distance you stood at (up close = a 10 px blob forever); now it
		-- follows the billboard's size and stays thin
		local h = info.AbsoluteSize.Y
		local thickness = if h > 10 then math.clamp(h * 0.012, 1, 3) else 2
		for _, d in ipairs(info:GetDescendants()) do
			if d:IsA("TextLabel") then
				d.TextStrokeTransparency = 1
				local stroke = d:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
				stroke.Color = Color3.new(0, 0, 0)
				stroke.Thickness = thickness
				stroke.LineJoinMode = Enum.LineJoinMode.Round
				stroke.Parent = d
			end
		end
	end
	outline()
	info:GetPropertyChangedSignal("AbsoluteSize"):Connect(outline)
end

-- every label of the billboard (the price keeps its green coin) gets the shop's rainbow colours,
-- turning ~15 times a second.
local function rainbowTitle(info: BillboardGui)
	if info:FindFirstChild("RainbowOn") then
		return
	end
	local flag = Instance.new("BoolValue")
	flag.Name = "RainbowOn"
	flag.Parent = info
	local colors: { Color3 } = ShopUiConfig.Ui.Rainbow
	local points: { ColorSequenceKeypoint } = {}
	for i, c in ipairs(colors) do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / #colors, c))
	end
	table.insert(points, ColorSequenceKeypoint.new(1, colors[1]))
	local gradients: { UIGradient } = {}
	for _, d in ipairs(info:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name ~= "Price" and d.Name ~= "Status" then
			local g = d:FindFirstChild("Rainbow") :: UIGradient? -- a baked one (Studio build) is reused
			if not g then
				g = Instance.new("UIGradient")
				g.Name = "Rainbow"
				g.Color = ColorSequence.new(points)
				g.Parent = d
			end
			d.TextColor3 = Color3.new(1, 1, 1) -- the gradient colours the white text
			table.insert(gradients, g :: UIGradient)
		end
	end
	task.spawn(function()
		local step = ShopUiConfig.Ui.RainbowDegreesPerSecond / 15
		while info.Parent do
			for _, g in ipairs(gradients) do
				g.Rotation = (g.Rotation + step) % 360
			end
			task.wait(1 / 15)
		end
	end)
end

local function register(tile: Instance)
	if not tile:IsA("BasePart") then
		return
	end
	local tier = tile:GetAttribute("Tier")
	local model = tile.Parent
	if type(tier) ~= "number" or not model then
		return
	end
	local crate = model:FindFirstChild("Crate")
	local anchor = model:FindFirstChild("Anchor")
	local info = anchor and anchor:FindFirstChild("Info")
	if info and info:IsA("BillboardGui") then
		restyle(info)
		if (Training.Tiers[tier].Mult or 0) >= 1000 then
			rainbowTitle(info)
		end
	end
	local box = crate and crate:FindFirstChild("Box")
	local bubbles = box and box:FindFirstChild("Bubbles") and (box.Bubbles :: any):FindFirstChild("Bubbles")
	local geyserAtt = box and box:FindFirstChild("GeyserAtt")
	local geyser = geyserAtt and geyserAtt:FindFirstChild("Geyser")
	local sparkles = {}
	local fxPart = model:FindFirstChild("Fx")
	if fxPart then
		for _, e in ipairs(fxPart:GetChildren()) do
			if e:IsA("ParticleEmitter") then
				table.insert(sparkles, { emitter = e, rate = e.Rate })
			end
		end
	end
	local glow = Instance.new("PointLight")
	glow.Range = 14
	glow.Brightness = 0
	glow.Color = Training.Tiers[tier].Bottle
	glow.Parent = box or tile
	table.insert(stations, {
		tile = tile,
		tier = tier,
		crate = if crate and crate:IsA("Model") then crate else nil,
		base = if crate then crate:GetAttribute("BaseCF") else nil,
		status = if info then info:FindFirstChild("Status") :: any else nil,
		price = if info then info:FindFirstChild("PriceRow") :: any else nil,
		bubbles = if bubbles and bubbles:IsA("ParticleEmitter") then bubbles else nil,
		baseRate = if bubbles and bubbles:IsA("ParticleEmitter") then bubbles.Rate else 0,
		geyser = if geyser and geyser:IsA("ParticleEmitter") then geyser else nil,
		sparkles = sparkles,
		glow = glow,
		unlocked = false,
	})
end

local function paint()
	for _, s in ipairs(stations) do
		local open = isUnlocked(s.tier)
		s.unlocked = open
		if s.status then
			s.status.Text = if open then Training.Ui.Unlocked else Training.Ui.Locked
			s.status.TextColor3 = if open then Training.Colors.Unlocked else Training.Colors.Locked
		end
		if s.price then
			s.price.Visible = not open
		end
		if s.bubbles then
			s.bubbles.Rate = if open then s.baseRate else s.baseRate * 0.3
		end
		for _, sp in ipairs(s.sparkles) do
			sp.emitter.Rate = if open then sp.rate else sp.rate * Training.Fx.LockedFactor
		end
	end
end

local function standingOn(s: Station, position: Vector3): boolean
	local localPos = s.tile.CFrame:PointToObjectSpace(position)
	local half = s.tile.Size / 2
	return math.abs(localPos.X) <= half.X + Training.Reach
		and math.abs(localPos.Z) <= half.Z + Training.Reach
		and localPos.Y > -2
		and localPos.Y < half.Y + 10
end

local rigs: { [Player]: any } = {}

local manualWanted = false
local manualAt = 0
local manualEvent = Instance.new("BindableEvent")
TrainingController.ManualChanged = manualEvent.Event -- fires (isOn) whenever the manual curl switches (HudController relabels the SHAKE tile)

local function markManual(on: boolean)
	if manualWanted ~= on then
		manualWanted = on
		manualEvent:Fire(on)
	end
end

local function setManual(on: boolean)
	if manualWanted == on then
		return
	end
	markManual(on)
	manualAt = os.clock()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("Curl")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(on)
	end
end

function TrainingController.ToggleManual()
	if not manualWanted then
		local state = StateController.GetValue("shakeBlocked")
		if state == true then
			return
		end
	end
	setManual(not manualWanted)
end

function TrainingController.IsManual(): boolean
	return manualWanted
end

-- the arm joints are Motor6D on classic rigs and AnimationConstraint on the newer ones (C0 is read-only there); both have a writable Transform that the Animator rewrites every frame, so we set it AFTER the animation step (Stepped)
local function motor(character: Model, name: string): any
	local m = character:FindFirstChild(name, true)
	return if m and (m:IsA("Motor6D") or m:IsA("AnimationConstraint")) then m else nil
end

-- R15 arm joints of a character (R6 or missing joints: ok = false, nothing is animated)
local function buildRig(character: Model): any
	local rs, re = motor(character, "RightShoulder"), motor(character, "RightElbow")
	local ls, le = motor(character, "LeftShoulder"), motor(character, "LeftElbow")
	if not (rs and re and ls and le) then
		return { char = character, ok = false }
	end
	return { char = character, ok = true, rightShoulder = rs, rightElbow = re, leftShoulder = ls, leftElbow = le }
end

-- The bottle lies across the fist while curling (a dumbbell grip): the hand weld's rest pose (attribute BaseC0, which ShakeController returns to after every jump) is turned Curl.Sideways degrees.
local function detachBottle(rig: any)
	local w = rig.weld
	if w and w.Parent then
		w:SetAttribute("BaseC0", rig.origAttr)
		w.C0 = rig.origC0
	end
	rig.weld = nil
end

local function attachBottle(rig: any, character: Model)
	local HOLD = Config.BottleHold
	local bottle = character:FindFirstChild(HOLD.ModelName)
	local handle = bottle and bottle:FindFirstChild("Handle")
	local w = handle and handle:FindFirstChild(HOLD.WeldName)
	if w ~= rig.weld then
		detachBottle(rig)
	end
	if w and w:IsA("Weld") and rig.weld == nil and not w:GetAttribute("Hugged") then
		rig.weld = w
		rig.origAttr = w:GetAttribute("BaseC0")
		rig.origC0 = if typeof(rig.origAttr) == "CFrame" then rig.origAttr else w.C0
		local target = rig.origC0 * CFrame.Angles(0, 0, math.rad(Training.Design.Curl.Sideways))
		w:SetAttribute("BaseC0", target)
		w.C0 = target
	end
end

local function restoreRig(rig: any)
	detachBottle(rig)
	if rig.ok then
		rig.rightShoulder.Transform = CFrame.new()
		rig.rightElbow.Transform = CFrame.new()
		rig.leftShoulder.Transform = CFrame.new()
		rig.leftElbow.Transform = CFrame.new()
	end
end

function TrainingController:Start()
	Players.LocalPlayer:GetAttributeChangedSignal("ManualCurl"):Connect(function()
		if Players.LocalPlayer:GetAttribute("ManualCurl") ~= true then
			markManual(false)
		end
	end)
	for _, tile in ipairs(CollectionService:GetTagged(Training.Tag)) do
		register(tile)
	end
	CollectionService:GetInstanceAddedSignal(Training.Tag):Connect(function(tile)
		task.defer(function()
			register(tile)
			paint()
		end)
	end)
	StateController.Observe("trainUnlocked", paint)
	task.defer(paint)
	-- glow on the tile you stand on + one rep per curl cycle (visual shake, fizz, popup) -- Heartbeat
	local lastRep = math.floor(os.clock() * Training.Design.Curl.On.Hz + 0.5)
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local now = os.clock()
		local training = Players.LocalPlayer:GetAttribute("Curling") == true -- standing on a pad OR the manual curl
		if manualWanted then
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 or humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump then
				setManual(false) -- walking or jumping ends it
			elseif now - manualAt > 1.5 and Players.LocalPlayer:GetAttribute("ManualCurl") ~= true then
				markManual(false) -- the server ended it (launch pad, speed)
			end
		end
		for _, st in ipairs(stations) do
			if (root.Position - st.tile.Position).Magnitude < Training.Ui.ShakeDistance then
				local on = st.unlocked and standingOn(st, root.Position)
				if on then
					training = true
				end
				if st.glow then
					st.glow.Brightness = if on then 2.2 + math.sin(now * 8) * 0.6 else 0
				end
			end
		end
		local hz = Training.Design.Curl.On.Hz
		local rep = math.floor(now * hz + 0.5) -- changes when the arm is at the top of the curl
		if rep ~= lastRep then
			lastRep = rep
			if training then
				ShakeController.Pulse()
				local perSecond = Players.LocalPlayer:GetAttribute("TrainingFizzPerSec")
				if type(perSecond) == "number" and perSecond > 0 then
					PopupController.QueueFizz(perSecond / hz)
				end
			end
		end
	end)

	-- the curl itself, for every player with the attribute Curling (Stepped = after the animation step; local only; the joints are reset when they step off)
	RunService.Stepped:Connect(function()
		local C = Training.Design.Curl
		local t = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local rig = rigs[player]
			if rig and rig.char ~= character then
				rigs[player] = nil
				rig = nil
			end
			if character and player:GetAttribute("Curling") == true then
				if not rig then
					rig = buildRig(character)
					rigs[player] = rig
				end
				if rig.ok then
					local ph = 0.5 - 0.5 * math.cos(t * C.On.Hz * 2 * math.pi)
					local range = C.On.Hi - C.On.Lo
					local right = math.rad(C.On.Lo + range * ph)
					rig.rightShoulder.Transform = CFrame.Angles(math.rad(C.Shoulder), 0, 0)
					rig.rightElbow.Transform = CFrame.Angles(right, 0, 0) -- only the right (bottle) arm curls, the left stays as it is
					attachBottle(rig, character)
				end
			elseif rig then
				restoreRig(rig)
				rigs[player] = nil
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		rigs[player] = nil
	end)
end

return TrainingController
