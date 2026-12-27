--!strict
-- Who is flying, and what the flight files share.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.logic.Signal)

export type Session = {
	id: number,
	courseId: string,
	course: any,
	startedAt: number,
	state: string, -- "flying" | "ended" | "finished" | "platform" (on the finish platform, choosing a gate)
	bottle: any,
	wings: any,
	takeoff: number,
	rings: { [number]: boolean },
	ringCount: number,
	lastRing: number, -- index of the last ring collected (combo = consecutive indices)
	streak: number,
	nextCheckpoint: number,
	feathers: number, -- retired (always 0)
	ringFizz: number, -- Fizz earned from rings this session (result card + telemetry)
	strikes: number,
	graceUntil: number,
	lastPos: Vector3?,
	lastSampleAt: number,
	lastSpeed: number,
	returnToken: number,
	result: any?,
	airFizz: number, -- Fizz earned in the air this session (telemetry)
	airFizzAt: number,
	maxSpeed: number, -- MAX x HardCapMult at launch (speed check)
	race: boolean?, -- a race-event flight: fixed gear, no progress, no wins here
	gate: string?, -- end gate used to clear ("x1" | "x3"), nil = the old single finish
	platformAt: number?, -- finish platform: when you landed on the deck
	triplePromptAt: number?, -- ... last R$84 prompt from the gold platform
	onTriple: boolean?, -- ... standing on the gold platform (a prompt opens when you step on it)
	platformWarned: boolean?, -- ... "FREE in 10 s" sent
	paidRetries: number,
	retryHold: boolean?, -- the player opened the purchase: the hub return waits for it
}
-- Hub tank MIRROR (seconds of soda flight): `left` at the moment `since` started (nil = not flying), `max` = the equipped bottle's tank,
-- `groundedAt` = last time the tick saw the player standing on the ground
type Tank = { left: number, max: number, since: number?, groundedAt: number? }

local FlightState: any = {}

-- Events hook in here (EventService: rings and clear rewards) without FlightService knowing about them:
FlightState.RingCollected = Signal.new() -- (player, courseId, ringIndex, course) after the server accepted a Fizz ring
FlightState.RaceFinished = Signal.new() -- (player, courseId, seconds) a RACE EVENT finish (no level progress, no LevelCleared)
FlightState.LevelCleared = Signal.new() -- (player, courseId, medal?, seconds, course, gate?) after a finish was accepted

FlightState.sessions = {} :: { [Player]: Session }
FlightState.retryCredits = {} :: { [Player]: number } -- paid retries that arrived after the flight was over (used on the next crash; this server only)
FlightState.hubMode = {} :: { [Player]: string } -- hub free-fly look ("fly" | "glide"), nil = off
FlightState.hubTank = {} :: { [Player]: Tank }
FlightState.nextId = 0
FlightState.teleportCooldown = {} :: { [Player]: number }

return FlightState
