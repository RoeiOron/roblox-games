--!strict
-- Teaches the dive once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local diveRemote = remotes:WaitForChild("Dive") :: RemoteEvent
local hintSeen = remotes:WaitForChild("HintSeen") :: RemoteEvent
local player = Players.LocalPlayer

local Tunnels = require(script.Parent.Tunnels)
type Tunnel = Tunnels.Tunnel

type Dive = Tunnels.Dive

local Rings = require(script.Parent.Rings)
local Portals = require(script.Parent.Portals)
local DiveReward = require(script.Parent.DiveReward)
local LandingBurst = require(script.Parent.LandingBurst)

local DiveLesson = {}

-- the dive lesson (one time): a bouncing sign on the tunnel + pulsing rings
local lessonDone = false
function DiveLesson.diveLearned(): boolean
	if lessonDone then
		return true
	end
	for entry in string.gmatch(player:GetAttribute("SeenHints") or "", "[^,]+") do
		if entry == "Dive" then
			lessonDone = true
			return true
		end
	end
	return false
end
local tipAtt = Instance.new("Attachment")
tipAtt.Name = "DiveLessonSign"
tipAtt.Parent = workspace.Terrain
DiveLesson.tip = Instance.new("BillboardGui")
DiveLesson.tip.Name = "DiveLesson"
DiveLesson.tip.Size = UDim2.fromOffset(230, 64)
DiveLesson.tip.AlwaysOnTop = true
DiveLesson.tip.LightInfluence = 0
DiveLesson.tip.Adornee = tipAtt
DiveLesson.tip.Enabled = false
DiveLesson.tip.Parent = player:WaitForChild("PlayerGui")
local tipText = Portals.makeLabel(DiveLesson.tip, "🪂 DIVE HERE", Color3.fromRGB(255, 235, 120))
local tipBase = Vector3.zero
local lastPulse = 0
RunService.RenderStepped:Connect(function()
	if DiveLesson.tip.Enabled then
		tipAtt.WorldPosition = tipBase + Vector3.new(0, math.abs(math.sin(os.clock() * 4)) * 2.5, 0)
	end
end)
function DiveLesson.showLesson(t: Tunnel?, pos: Vector3): boolean -- true = you're on the rings' side
	if not t or DiveLesson.diveLearned() then
		DiveLesson.tip.Enabled = false
		return false
	end
	-- on the rings' side of the trunk? (your direction from the trunk vs the tunnel's)
	local mine = Vector3.new(pos.X - t.center.X, 0, pos.Z - t.center.Z)
	local tunnelDir = Vector3.new(t.axis.X - t.center.X, 0, t.axis.Z - t.center.Z)
	local aligned = mine.Magnitude > 0.5 and tunnelDir.Magnitude > 0.5 and mine.Unit:Dot(tunnelDir.Unit) > 0.77
	tipText.Text = aligned and "🪂 JUMP NOW!" or "🪂 DIVE HERE"
	tipText.TextColor3 = aligned and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 235, 120)
	tipBase = Vector3.new(t.axis.X, pos.Y + 3, t.axis.Z)
	DiveLesson.tip.Enabled = true
	if os.clock() - lastPulse > 0.8 then -- the rings around your height pulse
		lastPulse = os.clock()
		for _, ring in Rings.used do
			if ring.plotName == t.plot.Name and math.abs(ring.y - pos.Y) < 30 then
				ring.flashAt = os.clock()
			end
		end
	end
	return aligned
end

diveRemote.OnClientEvent:Connect(function(kind, coins, drop)
	if kind ~= "Reward" or typeof(coins) ~= "number" or typeof(drop) ~= "number" then
		return
	end
	if not DiveLesson.diveLearned() then -- first dive done: the lesson is over for good
		lessonDone = true
		DiveLesson.tip.Enabled = false
		hintSeen:FireServer("Dive")
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		local feet = root.Position.Y - (hum and hum.HipHeight or 2) - root.Size.Y / 2
		LandingBurst.landingBurst(root.Position, feet, coins, drop)
	else
		DiveReward.showReward(coins, drop, {})
	end
end)

return DiveLesson
