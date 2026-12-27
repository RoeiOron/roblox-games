--!strict
-- What the fuel files share.

local Util = require(script.Parent.Parent.util.Util)

export type Car = {
	body: BasePart,
	pump: number,
	want: string, -- fuel type
	target: number, -- litres
	waiting: boolean,
	patienceEnds: number,
	gone: boolean,
	bubble: TextLabel,
	port: Attachment,
	guided: boolean?, -- the first-day cars: only the right fuel, stops at the line, can't detach early
}

export type Session = {
	player: Player,
	selected: string?,
	dispensed: number,
	holding: boolean,
	wrong: boolean?, -- some other fuel type went into the car
}

export type Pump = {
	index: number,
	tank: number, -- both sides of an island share its tanks (model attribute TankIndex)
	model: Model,
	holster: BasePart,
	holsterAtt: Attachment,
	beam: Beam,
	holsterPrompt: ProximityPrompt,
	car: Car?,
	nozzleWith: Player?, -- carried by
	attached: boolean, -- nozzle is in the car
	session: Session?,
	shownOpen: boolean?, -- last open/locked look applied by refreshScreens
}

local FuelState: any = {}

FuelState.pumps = {} :: { [number]: Pump }
FuelState.rng = Random.new()
FuelState.active = false
FuelState.acc, FuelState.pushAcc, FuelState.screenAcc = 0, 0, 0

FuelState.trafficAt = 0 -- os.clock() when the next passing car may start
FuelState.autoCars = true -- random fuel customers (off during the guided first day)
FuelState.traffic = {} :: { BasePart }
FuelState.limited = Util.limiter(0.05)

return FuelState
