--!strict
-- What the goo and recycler files share, and the labels on trash can and toilet.

local Carry = require(script.Parent.Parent.crew.Carry)
local Mess = require(script.Parent.Parent.cleaning.Mess)

-- sponge boots on the restroom wall (Rooms.MopRack: Mop1/Mop2 boot models + MopSlot1/MopSlot2 prompt anchors)
type MopSlot = { model: Model, prompt: ProximityPrompt, holder: Player? }

local GooState: any = {}

GooState.rng = Random.new()
GooState.goo = {} :: { BasePart }
GooState.walked = {} :: { [Player]: { last: Vector3, dist: number, leakAt: number } }
GooState.trashFill = 0 -- 0..100
GooState.toiletDirt = 0 -- 0..100

GooState.active = false
GooState.secAcc = 0
GooState.gooTaught = false -- Dad explains goo the first time someone leaks some (once per server)
GooState.leakPaused = false
GooState.mops = {} :: { [number]: MopSlot }

function GooState.showMop(k: number, on: boolean)
	local m = GooState.mops[k]
	if not m then
		return
	end
	for _, d in m.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = if on then 0 else 1
		end
	end
	m.prompt.ActionText = if on then "Take sponge boot" else "Hang sponge boot"
	if on then
		m.holder = nil
	end
end

-- cleaning needs a sponge boot in hand (maps without the rack don't ask for one)
function GooState.hasMop(plr: Player): boolean
	if next(GooState.mops) == nil then
		return true
	end
	local h = Carry.get(plr)
	if h and h.kind == "Mop" then
		return true
	end
	GooState.notify(plr, "🧽 Grab a sponge boot from the restroom wall first", "warn")
	return false
end

function GooState.refreshLabels()
	if GooState.trashLabel then
		GooState.trashLabel.Text = if GooState.trashFill >= 100
			then "🗑 FULL — take the bag"
			else string.format("🗑 %d%%", math.floor(GooState.trashFill))
	end
	GooState.toiletLabel.Text = if GooState.toiletDirt >= 50 then "🚽 Dirty! Clean me" else ""
	local bubble = GooState.toiletLabel.Parent :: Frame
	bubble.Visible = GooState.toiletDirt >= 50
	if GooState.trashCan then
		Mess.stench(GooState.trashCan, GooState.trashFill >= 100)
	end
	Mess.stench(GooState.toiletPart, GooState.toiletDirt >= 50)
end

return GooState
