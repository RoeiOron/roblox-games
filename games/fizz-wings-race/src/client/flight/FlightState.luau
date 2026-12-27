--!strict
-- What the flight files share.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local F = Config.Flight

export type Flight = {
	id: number,
	courseId: string,
	course: any,
	path: any, -- Shared.FlightPath for this course (straight or spline)
	pathD: number, -- last known distance along the course (speeds up path:Local)
	scrapeAt: number, -- next time a tunnel wall scrape may slow you again
	pos: Vector3,
	vel: Vector3,
	yaw: number,
	pitch: number,
	roll: number,
	speed: number,
	fuel: number,
	fuelMax: number,
	bottle: any,
	wings: any,
	startedAt: number,
	collected: { [number]: boolean },
	ringCount: number,
	streak: number,
	nextCheckpoint: number,
	boostUsed: { [number]: boolean },
	refuelUsed: { [number]: boolean }, -- refuel rings flown through this flight (Config.Flight.RefuelRing)
	active: boolean, -- physics running
	finished: boolean,
	ghost: { number },
	ghostAt: number,
	breakIgnore: { [Instance]: number },
	boosting: boolean,
	camCF: CFrame?,
	lastStatsAt: number,
	fuelStep: number, -- last fuel step reported to the server (bottle size)
	lastBoostReported: boolean,
	fuelReportAt: number, -- os.clock() of the last "Fuel" report (throttled: Config.Flight.FuelReportSeconds)
	awaitingResult: boolean, -- Finish sent, no Result / Hub yet (re-sent: FinishRetrySeconds x FinishRetries)
	air: any?, -- Honest level physics (Config.Flight.LevelAir + course.Air) for world levels, nil = Cruise model
	bottleIndex: number,
	wingIndex: number,
	finishGate: string?, -- end gate flown through ("x1" | "x3")
}

local FlightState: any = {}

FlightState.localPlayer = Players.LocalPlayer
FlightState.remotes = {} :: { [string]: RemoteEvent }

FlightState.flight = nil :: Flight?
FlightState.holdToken = 0 -- race-rewind countdown: a newer Restart / cleanup cancels the running one

-- ui

-- crash card: "Retry last ring for X Robux"

FlightState.retryPrice = nil :: number? -- on offer on the card now (0 = a saved credit), nil = no paid retry
FlightState.retryAsked = false -- the purchase was opened (or the countdown runs): ignore more presses
FlightState.retryToken = 0 -- cancels the countdown text

-- clear card: "+30 Wins / +120 Fizz"
-- clear card: the 3x WINS developer product

FlightState.tripleExtra = 0 -- Wins the 3x adds on top of this clear
FlightState.tripleDoneLocal = false -- bought on this card (the server confirms with the session value tripleDone)

FlightState.lines = {} :: { { frame: Frame, angle: number, r: number } }

-- input state
FlightState.boostHeld = false
FlightState.touchBoost = false
FlightState.mouseActive = false

FlightState.stickTouch = nil :: InputObject?
FlightState.stickVector = Vector2.zero

-- character state saved while flying
FlightState.savedCollide = {} :: { [BasePart]: boolean }
FlightState.savedFov = 70
FlightState.windSound = nil :: Sound?
FlightState.boostSound = nil :: Sound?
FlightState.exhaust = nil :: ParticleEmitter?
FlightState.ghostModel = nil :: Model?
FlightState.ghostPath = {} :: { Vector3 }
FlightState.debrisFolder = nil :: Folder?
FlightState.broken = {} :: { [BasePart]: number }
FlightState.castParams = nil :: RaycastParams?

-- Custom Speed
FlightState.CS = F.CustomSpeed
FlightState.speedPct = FlightState.CS.DefaultPercent

FlightState.speedSendToken = 0
FlightState.barFullShown = false

return FlightState
