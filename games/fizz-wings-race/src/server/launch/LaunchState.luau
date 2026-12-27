--!strict
-- What the launch files share: the state of each player and who stands on which pad.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local StateService = require(script.Parent.Parent.data.StateService)

export type LaunchResult = {
	kind: string, -- "Land" | "Explode"
	zone: number,
	meters: number,
	wins: number,
	secret: boolean,
	newBest: boolean,
	best: number,
}

export type Runtime = {
	state: string,
	token: number, -- bumped by every reset; delayed callbacks from an older launch check it and give up
	chargeId: number,
	chargeStart: number,
	readyAt: number, -- os.clock() before which StartCharge is ignored (after an explode)
	pad: BasePart?,
	lastPad: BasePart?,
	blockedPad: BasePart?, -- left with LeavePad: not re-occupied until the player steps off it
	worldId: number,
	humanoid: Humanoid?,
	root: BasePart?,
	standCFrame: CFrame?,
	walkSpeed: number?,
	flight: RBXScriptConnection?,
	trail: { Instance },
	pending: LaunchResult?, -- sent when the flight ends (or is cut short)
	clipMode: boolean,
	forceExplode: boolean,
	air: any?, -- lane air minigame state of the current flight (coins, rings, steering)
	characterConnections: { RBXScriptConnection },
	playerConnections: { RBXScriptConnection }, -- CharacterAdded / CharacterRemoving of the Player (disconnected on PlayerRemoving)
}

type FlightHandler = { Begin: (Player, number, BasePart) -> boolean, Abort: (Player) -> () }

local LaunchState: any = {}

LaunchState.LANE_DIRECTION = Config.Map.LaneDirection -- unit vector: pads face it, zones run along it
LaunchState.TANGENT_STEP = 0.01 -- alpha step used to find the flight direction from Formulas.ParabolaPoint

LaunchState.runtime = {} :: { [Player]: Runtime }
LaunchState.occupant = {} :: { [BasePart]: Player }
LaunchState.cooldownUntil = {} :: { [BasePart]: number }
LaunchState.pads = {} :: { BasePart }
LaunchState.rng = Random.new()
LaunchState.flightHandler = nil :: FlightHandler?

-- Helpers
function LaunchState.isFinite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

function LaunchState.setState(player: Player, rt: Runtime, state: string)
	rt.state = state
	StateService.SetSession(player, "launchState", state)
	local index = rt.pad and rt.pad:GetAttribute("PadIndex")
	StateService.SetSession(player, "launchPad", if type(index) == "number" then index else 0)
	StateService.SetSession(player, "shakeBlocked", state ~= "idle" and state ~= "pad")
end

-- studs from the floor to the HumanoidRootPart centre when standing
function LaunchState.rootOffset(humanoid: Humanoid, root: BasePart): number
	if humanoid.RigType == Enum.HumanoidRigType.R15 then
		return humanoid.HipHeight + root.Size.Y / 2
	end
	return root.Size.Y / 2 + 2 -- R6: legs are 2 studs
end

function LaunchState.topOf(part: BasePart): number
	return part.Position.Y + part.Size.Y / 2
end

function LaunchState.liveCharacter(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not (root and root:IsA("BasePart")) then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- same footprint test as Zones.OnLaunchPad, but returns the pad
function LaunchState.onPad(pad: BasePart, position: Vector3, extra: number): boolean
	local localPos = pad.CFrame:PointToObjectSpace(position)
	local half = pad.Size / 2
	return math.abs(localPos.X) <= half.X + extra
		and math.abs(localPos.Z) <= half.Z + extra
		and localPos.Y >= -half.Y
		and localPos.Y <= half.Y + Config.Shake.PadHeight
end

function LaunchState.padAt(position: Vector3): BasePart?
	for _, pad in ipairs(LaunchState.pads) do
		if LaunchState.onPad(pad, position, Config.Shake.PadTolerance) then
			return pad
		end
	end
	return nil
end

return LaunchState
