--!strict
-- Everything on screen during a shift. Updates it when the station changes and keeps it clear of
-- the top bar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- the station does not exist in lobby servers
end

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent

local HudParts = require(script.Parent.HudParts)
local QuestPanel = require(script.Parent.QuestPanel)
local Meters = require(script.Parent.Meters)
require(script.Parent.NoteList)
local ControlHints = require(script.Parent.ControlHints)
local LobbyButton = require(script.Parent.LobbyButton)
local TopNotices = require(script.Parent.TopNotices)
require(script.Parent.Notifications)
require(script.Parent.DayReport)

-- State
local snap: { [string]: any }? = nil

StateRemote.OnClientEvent:Connect(function(s: { [string]: any })
	snap = s
	Meters.moneyLabel.Text = Config.fmt(s.cash)
	Meters.apLabel.Text = tostring(s.ap)
	-- reputation marker slides along the track
	local rp = math.clamp(s.reputation / 100, 0, 1)
	Meters.repMarker.Position = UDim2.new(rp, 0, 0, -8)
	Meters.thumbs.Rotation = if rp < 0.35 then 180 else 0
	-- suspicion fills the 3 segments in turn (yellow, orange, red); the base part is striped
	local sp = math.clamp(s.suspicion / Config.SuspicionMax, 0, 1) * 3
	local bp = math.clamp((s.suspicionBase or 0) / Config.SuspicionMax, 0, 1) * 3
	local tint = if sp < 1
		then Color3.fromRGB(240, 200, 40)
		elseif sp < 2 then Color3.fromRGB(240, 140, 40)
		else Color3.fromRGB(230, 50, 45)
	for i = 1, 3 do
		Meters.segFills[i].Size = UDim2.fromScale(math.clamp(sp - (i - 1), 0, 1), 1)
		Meters.segFills[i].BackgroundColor3 = tint
		Meters.segBases[i].Size = UDim2.fromScale(math.clamp(bp - (i - 1), 0, 1), 1)
	end
	Meters.pupil.Size = UDim2.fromOffset(12 + sp * 2, 12 + sp * 2)
	QuestPanel.storeLabel.Text = if s.phase == "Day" then "" else "STORE CLOSED"
	LobbyButton.lobbyBtn.Visible = s.phase ~= "Day"
	QuestPanel.drawObjective(s.objective)
	local parts = s.shipParts or 0
	local insp = s.inspector or 0
	if parts * 10 + insp ~= QuestPanel.lastShipParts then
		QuestPanel.lastShipParts = parts * 10 + insp
		local max = Config.ShipPartsMax or 5
		QuestPanel.shipLabel.Text = if parts < max
			then string.format("\u{1F6F8} Ship repair %d/%d", parts, max)
			elseif insp >= 2 then "\u{1F6F8} Ship fixed · \u{1F575} Passed " .. string.rep("\u{2B50}", insp)
			else "\u{1F6F8} Ship fixed! \u{1F575} Inspector coming…"
		TweenService:Create(
			QuestPanel.shipFill,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad),
			{ Size = UDim2.fromScale(math.clamp(parts / max, 0, 1), 1) }
		):Play()
	end
	-- live alerts become hints in the action row
	local c = s.counts or {}
	if (c.goo or 0) > 0 then
		ControlHints.actText.Text = "Interact   ·   🟢 goo on the floor!"
	elseif (c.queue or 0) > 0 then
		ControlHints.actText.Text = string.format("Interact   ·   🧍 %d waiting at the register", c.queue)
	elseif s.saving == false then
		ControlHints.actText.Text = "Interact   ·   ⚠ progress not saving"
	else
		ControlHints.actText.Text = "Interact"
	end
	local _ = ControlHints.actRow
	TopNotices.setCars(c.cars or 0)
end)

RunService.RenderStepped:Connect(function()
	local s = snap
	if not s then
		return
	end
	QuestPanel.dayLabel.Text = "Day " .. tostring(s.day)
	if s.phase == "Day" then
		local frac = 1 - math.clamp((s.phaseEndsAt - Workspace:GetServerTimeNow()) / Config.DayLength, 0, 1)
		local hours = Config.OpenHour + frac * (Config.CloseHour - Config.OpenHour)
		local h = math.floor(hours)
		local m = math.floor((hours - h) * 60 / 5) * 5
		QuestPanel.timeLabel.Text = string.format("%02d:%02d", h, m)
	else
		QuestPanel.timeLabel.Text = "07:30"
	end
end)

-- follow Roblox's top bar: day/time + quest just under it, lobby button and notices beside/under it
local function layoutTop()
	local inset = GuiService.TopbarInset
	local barBottom = math.max(inset.Max.Y, 36)
	local topY = math.max(88, (barBottom + 8) / HudParts.scale.Scale)
	QuestPanel.dayBand.Position = UDim2.fromOffset(0, topY)
	QuestPanel.dayLabel.Position = UDim2.fromOffset(16, topY)
	QuestPanel.timeLabel.Position = UDim2.fromOffset(180, topY)
	QuestPanel.storeLabel.Position = UDim2.fromOffset(330, topY)
	QuestPanel.questY = topY + 66
	QuestPanel.questBox.Position = UDim2.fromOffset(0, QuestPanel.questY)
	-- lobby: right of the Roblox buttons, centred in the bar
	local h = math.clamp(inset.Height - 12, 32, 44)
	LobbyButton.lobbyBtn.Size = UDim2.fromOffset(110, h)
	LobbyButton.lobbyBtn.Position = UDim2.fromOffset(inset.Min.X + 10, inset.Min.Y + inset.Height / 2)
	TopNotices.topStack.Position = UDim2.new(0.5, 0, 0, barBottom + 6)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layoutTop)
HudParts.scale:GetPropertyChangedSignal("Scale"):Connect(layoutTop)
layoutTop()

return nil
