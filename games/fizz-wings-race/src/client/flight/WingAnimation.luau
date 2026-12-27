--!strict
-- Folds and spreads everyone's wings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local F = Config.Flight
local RAD = math.rad

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local WingAnimation: any = {}

-- Wings (WingForge models welded by FlightService). Every client eases each character's FlightWings welds between
-- the FoldedC0 and SpreadC0 attributes when FlightWings.Spread changes (Config.Flight.WingAnim.SpreadSeconds). The
-- local player's spread wings also roll with the turn (WingTilt), lift when stalled and flap while boosting.
local WA = F.WingAnim
local wingAlpha: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local wingTilted: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
WingAnimation.localWingTilt = nil :: { steer: number, stall: boolean, flap: number }?

local function poseWings(wings: Instance, alpha: number, tilt: { steer: number, stall: boolean, flap: number }?)
	local e = alpha * alpha * (3 - 2 * alpha) -- smoothstep
	for _, weld in ipairs(wings:GetDescendants()) do
		if weld:IsA("Weld") then
			local folded, spread = weld:GetAttribute("FoldedC0"), weld:GetAttribute("SpreadC0")
			if typeof(folded) == "CFrame" and typeof(spread) == "CFrame" then
				local c0 = folded:Lerp(spread, e)
				if tilt then
					-- extra roll around the torso's Y axis through the hinge, on top of the Spread pose
					local s = if weld:GetAttribute("Side") == "Right" then 1 else -1
					local lift = if tilt.stall then RAD(WA.StallLift) else 0
					local angle = (tilt.steer * RAD(F.WingTilt) + s * (tilt.flap - lift)) * e
					c0 = CFrame.new(c0.Position) * CFrame.Angles(0, angle, 0) * c0.Rotation
				end
				weld.C0 = c0
			end
		end
	end
end

function WingAnimation.animateWings(dt: number)
	local mine = FlightState.localPlayer.Character
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local wings = character and character:FindFirstChild("FlightWings")
		if not wings then
			continue
		end
		local target = if wings:GetAttribute("Spread") == true then 1 else 0
		local tilt = if character == mine then WingAnimation.localWingTilt else nil
		local alpha = wingAlpha[wings]
		if alpha == nil then
			wingAlpha[wings] = target -- first sight (respawn / new wings / late join): no animation
			poseWings(wings, target, tilt)
		elseif alpha ~= target or tilt or wingTilted[wings] then
			local step = dt / WA.SpreadSeconds
			alpha = if target > alpha then math.min(target, alpha + step) else math.max(target, alpha - step)
			wingAlpha[wings] = alpha
			poseWings(wings, alpha, tilt)
		end
		wingTilted[wings] = tilt ~= nil
	end
end

function WingAnimation.wingTilt(f: Flight, steer: number, t: number)
	WingAnimation.localWingTilt = {
		steer = steer,
		stall = f.speed < f.wings.StallSpeed,
		flap = if f.boosting then math.sin(t * WA.FlapRate) * RAD(WA.FlapAngle) else 0,
	}
end

return WingAnimation
