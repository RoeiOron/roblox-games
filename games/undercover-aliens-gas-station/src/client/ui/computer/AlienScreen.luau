--!strict
-- The computer in the back room: opens and closes it, and ends the day.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- the station does not exist in lobby servers
end

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ComputerRemote = Remotes:WaitForChild("Computer") :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent

local Desktop = require(script.Parent.Desktop)
local StationNow = require(script.Parent.StationNow)
local Windows = require(script.Parent.Windows)
local ShopApp = require(script.Parent.ShopApp)
local UpgradeApps = require(script.Parent.UpgradeApps)
require(script.Parent.HelpApp)
require(script.Parent.BoostOffers)

Windows.appIcon(1, "👽", "Alien", Color3.fromRGB(60, 120, 80), function()
	Windows.openWindow("Alien")
	UpgradeApps.drawUp(UpgradeApps.upWins.Alien)
end)
Windows.appIcon(2, "🏪", "Upgrade", Color3.fromRGB(230, 140, 30), function()
	Windows.openWindow("Upgrade")
	UpgradeApps.drawUp(UpgradeApps.upWins.Upgrade)
end)
ShopApp.shopIconTile = Windows.appIcon(3, "🛒", "Shop", ShopApp.SHOP_BLUE, function()
	Windows.openWindow("Shop")
	ShopApp.drawShop()
end)
Windows.appIcon(4, "❓", "Help", Color3.fromRGB(90, 96, 110), function()
	Windows.openWindow("Help")
end)

-- open / close / state
-- while the Alien Screen is open: no walking or jumping, the camera stays put, the mouse is free (like the register app)
local frozen: { hum: Humanoid, speed: number, jump: number, height: number, cam: Enum.CameraType }? = nil
local function freeze(on: boolean)
	local cam = Workspace.CurrentCamera
	if on and not frozen then
		local hum = Desktop.player.Character and Desktop.player.Character:FindFirstChildOfClass("Humanoid")
		if not hum then
			return
		end
		frozen =
			{ hum = hum, speed = hum.WalkSpeed, jump = hum.JumpPower, height = hum.JumpHeight, cam = cam.CameraType }
		hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
		local hold = cam.CFrame
		RunService:BindToRenderStep("AlienScreenHold", Enum.RenderPriority.Last.Value, function()
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = hold
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end)
	elseif not on and frozen then
		local f = frozen
		frozen = nil
		RunService:UnbindFromRenderStep("AlienScreenHold")
		if f.hum.Parent then
			f.hum.WalkSpeed, f.hum.JumpPower, f.hum.JumpHeight = f.speed, f.jump, f.height
		end
		cam.CameraType = if f.cam ~= Enum.CameraType.Scriptable then f.cam else Enum.CameraType.Custom
	end
end
Desktop.player.CharacterAdded:Connect(function()
	-- respawned while the screen was open: drop the hold (the new character has its own speeds)
	if frozen then
		RunService:UnbindFromRenderStep("AlienScreenHold")
		frozen = nil
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		Desktop.dim.Visible = false
	end
end)

local function close()
	Desktop.dim.Visible = false
	freeze(false)
end
Desktop.exitBtn.Activated:Connect(close)
-- END DAY is a crew vote (server: Station); the first tap only arms it, so a stray tap never closes the store
local endArmedUntil = 0
local function myVote(): boolean
	local v = StationNow.snap.endVote
	return type(v) == "table" and table.find(v.voters or {}, Desktop.player.UserId) ~= nil
end
local function endDayText()
	local v = StationNow.snap.endVote
	local tally = if type(v) == "table" and (v.need or 1) > 1
		then string.format(" (%d/%d)", v.count or 0, v.need)
		else ""
	if os.clock() < endArmedUntil then
		Desktop.endDay.Text = "Tap again ✔"
	elseif myVote() then
		Desktop.endDay.Text = "Voted" .. tally
	else
		Desktop.endDay.Text = (if type(v) == "table" and (v.need or 1) > 1 then "Vote: End Day" else "End Day") .. tally
	end
end
Desktop.endDay.Activated:Connect(function()
	if os.clock() >= endArmedUntil and not myVote() then
		endArmedUntil = os.clock() + 3
		endDayText()
		return
	end
	endArmedUntil = 0
	ComputerRemote:FireServer({ op = "endDay" })
	close()
end)

ComputerRemote.OnClientEvent:Connect(function(msg: { [string]: any })
	if msg.ordered then
		-- the order went through: back to the station, the guide arrow points at the truck
		task.delay(0.4, close)
		return
	end
	if msg.open then
		Desktop.dim.Visible = true
		freeze(true)
		-- the guided first order opens straight on the Shop: the desktop step lost new players (funnel: intro
		-- -> first order was the biggest drop, and the Upgrade icon looks like a shop)
		if ShopApp.guidedOrder() then
			Windows.openWindow("Shop")
		else
			Windows.openWindow("") -- desktop first
		end
		ShopApp.drawShop()
		ShopApp.drawShop() -- (the first pass makes the Shop icon's guide arrow)
	end
end)

StateRemote.OnClientEvent:Connect(function(s: { [string]: any })
	StationNow.snap = s
	Desktop.idLabel.Text = "ID: <b>" .. string.upper(Desktop.player.DisplayName) .. "</b> ✏️"
	Desktop.endDay.Visible = s.phase == "Day"
	endDayText()
	if Desktop.dim.Visible then
		ShopApp.drawShop()
		UpgradeApps.drawUp(UpgradeApps.upWins.Upgrade)
		UpgradeApps.drawUp(UpgradeApps.upWins.Alien)
	end
end)

RunService.RenderStepped:Connect(function()
	if not Desktop.dim.Visible then
		return
	end
	-- the guide arrows bounce
	local bob = math.abs(math.sin(os.clock() * 5)) * 8
	if ShopApp.guideArrow then
		ShopApp.guideArrow.Position = UDim2.new(0.5, 0, 0, -2 - bob)
	end
	if ShopApp.shopIconArrow then
		ShopApp.shopIconArrow.Position = UDim2.new(1, 10 + bob, 0.5, 0)
	end
	local s = StationNow.snap
	local hhmm = "07:30"
	if s.phase == "Day" and s.phaseEndsAt then
		local frac = 1 - math.clamp((s.phaseEndsAt - Workspace:GetServerTimeNow()) / Config.DayLength, 0, 1)
		local hours = Config.OpenHour + frac * (Config.CloseHour - Config.OpenHour)
		hhmm = string.format("%02d:%02d", math.floor(hours), math.floor((hours % 1) * 60 / 5) * 5)
	end
	Desktop.clockLabel.Text = string.format("📶 🔈   %s   Day %d", hhmm, s.day or 1)
end)

return nil
