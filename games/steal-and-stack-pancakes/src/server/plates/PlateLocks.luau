--!strict
-- Locking a plate against thieves: the pad, the remote lock, the countdown, and breaking a rival's lock.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)
local WorldSigns = require(Shared.logic.WorldSigns)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local PlateDisplay = require(Server.plates.PlateDisplay)
local Plates = require(Server.plates.Plates)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent
local LockRemote = Remotes.Lock :: RemoteEvent

local PlateLocks = {}

local PAD_OPEN = Color3.fromRGB(230, 50, 50)
local PAD_LOCKED = Color3.fromRGB(60, 200, 90)
local TIMER_SAFE = Color3.fromRGB(120, 220, 255)
local TIMER_ENDING = Color3.fromRGB(255, 150, 40)
local ENDING_SOON = 10

local function pressPad(plate: BasePart)
	local pad = plate:FindFirstChild("LockButton") :: BasePart?
	if not pad then
		return
	end
	local up = pad.CFrame
	pad.CFrame = up - Vector3.new(0, 0.25, 0)
	task.delay(0.35, function()
		pad.CFrame = up
	end)
end

local function canLock(player: Player, session: PlayerData.Session, plate: BasePart, fromPad: boolean): boolean
	local now = os.time()
	if session.PlateLockedUntil > now then
		Notify:FireClient(player, ("Already locked (%ds left)"):format(session.PlateLockedUntil - now), "info")
		return false
	end
	if session.ManualLockReadyAt > now then
		Notify:FireClient(player, ("Lock ready in %ds"):format(session.ManualLockReadyAt - now), "bad")
		return false
	end
	if fromPad then
		return true
	end
	if not PlayerData.hasPass(player, "AutoLock") then
		Notify:FireClient(player, "Step on the 🔒 LOCK pad in your base to lock it", "info")
		return false
	end
	local root = Characters.root(player)
	if not root or (root.Position - plate.Position).Magnitude > PlateSettings.REMOTE_LOCK_RANGE then
		Notify:FireClient(player, "Too far from your plate to lock - get closer", "bad")
		return false
	end
	return true
end

local function tryLock(player: Player, fromPad: boolean)
	local session = PlayerData.getSession(player)
	local plate = Plates.plateOf[player]
	if not session or not plate or not canLock(player, session, plate, fromPad) then
		return
	end
	local lockFor = PlateSettings.LOCK_TIME
		+ (if PlayerData.hasPass(player, "VIP") then PlateSettings.VIP_LOCK_BONUS else 0)
	session.PlateLockedUntil = os.time() + lockFor
	session.ManualLockReadyAt = session.PlateLockedUntil + PlateSettings.LOCK_COOLDOWN
	PlayerData.sync(player)
	Plates.refreshSign(player)
	Notify:FireClient(player, ("🔒 Plate locked for %ds"):format(lockFor), "good")
	Sfx:FireClient(player, "lock")
	pressPad(plate)
end

function PlateLocks.forceLock(player: Player, seconds: number)
	local session = PlayerData.getSession(player)
	if not session then
		return
	end
	session.PlateLockedUntil = math.max(session.PlateLockedUntil, os.time() + seconds)
	PlayerData.sync(player)
	Plates.refreshSign(player)
	Notify:FireClient(player, ("🛡 Plate locked for %d minutes"):format(seconds // 60), "good")
	Sfx:FireClient(player, "lock")
end

-- breaking a rival's lock

local function lockedUntil(plate: Instance): number
	return tonumber(plate:GetAttribute("LockedUntil")) or 0
end

-- The locked plate of someone else that this player is standing at.
function PlateLocks.nearLockedRival(player: Player): BasePart?
	local root = Characters.root(player)
	if not root then
		return nil
	end
	for _, plate in ipairs(workspace.Plates:GetChildren()) do
		local owner = plate:GetAttribute("Owner")
		local isNear = (plate.Position - root.Position).Magnitude <= PlateSettings.NEAR_RANGE + 6
		if owner ~= player.UserId and owner ~= 0 and isNear and lockedUntil(plate) > os.time() then
			return plate
		end
	end
	return nil
end

-- Returns false when there is nothing to break, for example when the lock ran out during the purchase.
function PlateLocks.breakNearbyLock(player: Player): boolean
	local plate = PlateLocks.nearLockedRival(player)
	if not plate then
		return false
	end
	if plate:GetAttribute("Bot") then
		plate:SetAttribute("LockedUntil", 0)
		PlateDisplay.showDome(plate, false)
		Notify:FireClient(player, "🔓 Lock broken - grab!", "good")
		return true
	end
	local victim = Plates.ownerOf(plate)
	local session = victim and PlayerData.getSession(victim)
	if not victim or not session then
		return false
	end
	session.PlateLockedUntil = 0
	PlayerData.sync(victim)
	Plates.refreshSign(victim)
	Notify:FireClient(victim, ("🔓 %s BROKE your plate lock!"):format(player.DisplayName), "bad")
	Notify:FireClient(player, ("🔓 %s's plate is open - grab!"):format(victim.DisplayName), "good")
	Sfx:FireClient(victim, "robbed")
	return true
end

-- countdowns

local function countdownBoard(plate: BasePart): BillboardGui
	local existing = plate:FindFirstChild("LockTimer") :: BillboardGui?
	if existing then
		return existing
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "LockTimer"
	bb.Size = WorldSigns.size(220, 64)
	-- Above the dome. The plate is a cylinder on its side, so "up" has to be turned into its own directions.
	bb.StudsOffsetWorldSpace = plate.CFrame:VectorToObjectSpace(Vector3.new(0, PlateSettings.RADIUS + 12, 0))
	bb.MaxDistance = 80
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = InterfaceSettings.FONT_WORLD
	t.TextScaled = true
	t.TextStrokeColor3 = Color3.fromRGB(30, 20, 15)
	t.TextStrokeTransparency = 0
	t.Parent = bb
	bb.Parent = plate
	return bb
end

local function refreshCountdown(plate: BasePart)
	local left = lockedUntil(plate) - os.time()
	local isLocked = left > 0 and plate:GetAttribute("Owner") ~= 0
	local board = countdownBoard(plate)
	local timer = board:FindFirstChildOfClass("TextLabel") :: TextLabel
	board.Enabled = isLocked
	if isLocked then
		timer.Text = ("🔒 %ds"):format(left)
		timer.TextColor3 = if left <= ENDING_SOON then TIMER_ENDING else TIMER_SAFE
	end
	local pad = plate:FindFirstChild("LockButton") :: BasePart?
	if pad then
		pad.Color = if isLocked then PAD_LOCKED else PAD_OPEN
		PlateDisplay.setSign(pad, if isLocked then ("🔒 %ds"):format(left) else "STEP TO LOCK")
	end
end

local function refreshAllCountdowns()
	for _, plate in ipairs(workspace.Plates:GetChildren()) do
		refreshCountdown(plate)
	end
end

function PlateLocks.init()
	LockRemote.OnServerEvent:Connect(function(player: Player)
		tryLock(player, false)
	end)

	local readyAt: { [Player]: number } = {}
	for _, plate in ipairs(workspace.Plates:GetChildren()) do
		plate.LockButton.Touched:Connect(function(hit)
			local player = Characters.fromTouch(hit)
			if not player or plate:GetAttribute("Owner") ~= player.UserId then
				return
			end
			local now = os.clock()
			if (readyAt[player] or 0) <= now then
				readyAt[player] = now + 3
				tryLock(player, true)
				refreshAllCountdowns()
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for player in pairs(Plates.plateOf) do
				Plates.refreshSign(player)
			end
			refreshAllCountdowns()
		end
	end)
end

return PlateLocks
