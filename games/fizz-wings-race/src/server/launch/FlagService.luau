--!strict
-- Best-launch flags. Every player in the server gets a flag with their name standing where their best launch
-- (profile.bestDistance) landed. It moves when they beat it, is removed on /reset (best = 0) and when they leave.
--
-- On join     flag at the best landing Z; X = a launch-pad column picked from the UserId (the exact X is not saved)
-- New best    DataService.Changed (bestDistance rises at release) -> a short timer waits for launchState "landed" and puts the
--             flag where the player landed (exact spot). If the flight is cut short (reset, death, leave) it uses the pad column.
-- No change to LaunchService: it only reads the launchState session value. No per-frame loop (a 0.1 s poll for a few seconds).
--
-- API
--   FlagService.Remove(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local MapService = require(script.Parent.Parent.world.MapService)
local StateService = require(script.Parent.Parent.data.StateService)

local F = Config.Flags
local STYLE = Config.UiStyle

local FlagService = { Priority = 14 }

local flags: { [Player]: Model } = {}
local shown: { [Player]: number } = {} -- best distance the flag stands for
local watchers: { [Player]: number } = {} -- bumped to cancel a pending landing watch

-- Building
local function getFolder(): Folder
	local existing = Workspace:FindFirstChild(F.FolderName)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = F.FolderName
	created.Parent = Workspace
	return created
end

local function flagPart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = parent
	return p
end

local function styleLabel(label: TextLabel)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new(STYLE.Font)
	label.TextColor3 = STYLE.TextColor
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Color = STYLE.StrokeColor
	stroke.Thickness = STYLE.StrokeThickness
	stroke.Parent = label
end

-- Built around the origin; the Base centre is the model pivot (PivotTo moves it to the ground spot).
local function buildFlag(player: Player): Model
	local model = Instance.new("Model")
	model.Name = "Flag_" .. player.Name
	local baseSize, poleSize, clothSize = F.BaseSize, F.PoleSize, F.ClothSize
	local base = flagPart(model, "Base", baseSize, Vector3.new(0, baseSize.Y / 2, 0), F.BaseColor)
	local pole = flagPart(model, "Pole", poleSize, Vector3.new(0, baseSize.Y + poleSize.Y / 2, 0), F.PoleColor)
	local cloth = flagPart(
		model,
		"Cloth",
		clothSize,
		Vector3.new(poleSize.X / 2 + clothSize.X / 2, baseSize.Y + poleSize.Y - clothSize.Y / 2 - 0.5, 0),
		F.Colors[player.UserId % #F.Colors + 1]
	)
	cloth.Material = Enum.Material.Fabric
	model.PrimaryPart = base

	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(F.LabelSize.X, F.LabelSize.Y)
	gui.StudsOffsetWorldSpace = Vector3.new(0, poleSize.Y / 2 + F.LabelLift, 0)
	gui.MaxDistance = F.LabelMaxDistance
	gui.LightInfluence = 0
	gui.Adornee = pole
	gui.Parent = pole
	local nameLine = Instance.new("TextLabel")
	nameLine.Name = "NameLine"
	nameLine.Size = UDim2.fromScale(1, 0.55)
	styleLabel(nameLine)
	nameLine.Parent = gui
	local bestLine = Instance.new("TextLabel")
	bestLine.Name = "BestLine"
	bestLine.Size = UDim2.fromScale(1, 0.45)
	bestLine.Position = UDim2.fromScale(0, 0.55)
	styleLabel(bestLine)
	bestLine.Parent = gui
	return model
end

local function setLabels(model: Model, player: Player, meters: number)
	local pole = model:FindFirstChild("Pole")
	local gui = pole and pole:FindFirstChild("Label")
	if not gui then
		return
	end
	local nameLine = gui:FindFirstChild("NameLine")
	local bestLine = gui:FindFirstChild("BestLine")
	if nameLine and nameLine:IsA("TextLabel") then
		nameLine.Text = (string.gsub(F.NameLine, "{name}", function()
			return player.DisplayName
		end))
	end
	if bestLine and bestLine:IsA("TextLabel") then
		bestLine.Text = Format.Meters(meters)
	end
end

-- Placing
local function padColumnOffset(player: Player): number -- sideways offset of the pad column picked from the UserId
	local count = Config.Launch.PadCount
	return ((player.UserId % count) + 1 - (count + 1) / 2) * Config.Launch.PadSpacing
end

-- at = exact landing position, or nil = the pad column picked from the UserId
local function place(player: Player, meters: number, at: Vector3?)
	if player.Parent == nil or meters <= 0 then
		return
	end
	local profile = DataService.Get(player)
	local worldId = if profile and type(profile.currentWorld) == "number" then profile.currentWorld else 1
	local laneStart = MapService.GetLaneStart(worldId) or MapService.GetLaneStart(1)
	if not laneStart then
		return
	end
	local landingZ = Formulas.LandingZ(worldId, meters)
	local dir = Config.Map.LaneDirection
	local perp = Vector3.new(dir.Z, 0, -dir.X)
	local lateral = if at then (at - laneStart):Dot(perp) else padColumnOffset(player)
	local position = Vector3.new(laneStart.X, laneStart.Y, laneStart.Z) + dir * landingZ + perp * lateral

	local model = flags[player]
	if not model or not model.Parent then
		model = buildFlag(player)
		flags[player] = model
		model.Parent = getFolder()
	end
	setLabels(model, player, meters)
	model:PivotTo(CFrame.new(position.X, position.Y + F.BaseSize.Y / 2, position.Z))
	shown[player] = meters
end

function FlagService.Remove(player: Player)
	watchers[player] = (watchers[player] or 0) + 1
	shown[player] = nil
	local model = flags[player]
	flags[player] = nil
	if model then
		model:Destroy()
	end
end

-- A new best was just paid at release: wait for the landing, then put the flag where the player stands.
local function watchLanding(player: Player, meters: number)
	local token = (watchers[player] or 0) + 1
	watchers[player] = token
	task.spawn(function()
		local deadline = os.clock() + F.LandingWaitSeconds
		local seenFlying = false
		while os.clock() < deadline do
			if watchers[player] ~= token or player.Parent == nil then
				return
			end
			local state = StateService.GetSession(player, "launchState")
			if state == "flying" then
				seenFlying = true
			elseif state == "landed" then
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				place(player, meters, if root and root:IsA("BasePart") then root.Position else nil)
				return
			elseif seenFlying then
				break -- reset, death or leave before the landing
			end
			task.wait(F.LandingPollSeconds)
		end
		if watchers[player] == token and player.Parent ~= nil then
			place(player, meters, nil)
		end
	end)
end

-- Lifecycle
function FlagService:Init() end

function FlagService:Start()
	DataService.OnLoaded(function(player, profile)
		local best = tonumber(profile.bestDistance) or 0
		if best > 0 then
			place(player, best, nil)
		end
	end)

	DataService.Changed:Connect(function(player: Player, changed: { [string]: any }, profile: any)
		if not changed.bestDistance then
			return
		end
		local best = tonumber(profile.bestDistance) or 0
		if best <= 0 then
			FlagService.Remove(player)
		elseif best > (shown[player] or 0) then
			watchLanding(player, best)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		FlagService.Remove(player)
		watchers[player] = nil
	end)
end

return FlagService
