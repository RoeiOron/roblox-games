--!strict
-- What the thief files share.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local B = Config.Bully

type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
export type Bully = {
	model: Model,
	target: Player,
	plot: Model?,
	mode: string,
	tier: number,
	scale: number,
	t0: number,
	life: number,
	state: string,
	readyAt: number,
	down: boolean,
	shoved: boolean,
	punches: number,
	hits: number,
	lastPunch: number,
	lastSay: number,
	lastTaunt: number,
	done: boolean,
	stolen: { any },
	cap: number,
	fruit: BasePart?,
	pickUntil: number?,
	walkSince: number?,
	climb: Climb?,
	tween: Tween?,
	climbTrack: AnimationTrack?,
	poise: number,
	poiseT: number,
	groundY: number,
	runUntil: number?,
	maxHp: number,
	name: string,
}

local ThiefState: any = {}

ThiefState.R = nil -- RagdollService
ThiefState.Brain = nil -- DummyBrain (faces)
ThiefState.notify = nil :: RemoteEvent?
ThiefState.fx = nil :: RemoteEvent?
ThiefState.bugsRemote = nil :: RemoteEvent?

ThiefState.CLIMB_ANIM = "rbxassetid://507765644" -- Roblox's default R15 climb
ThiefState.DROP = 45
ThiefState.TICK = 0.2
ThiefState.FRUIT_ICON = {
	Apple = "🍎",
	Orange = "🍊",
	Mango = "🥭",
	Cherry = "🍒",
	["Raindrop Berry"] = "🫐",
	["Candy Puff"] = "🍬",
	Gem = "💎",
	["Moon Rock"] = "🌑",
	["Star Fruit"] = "⭐",
	["Mini Planet"] = "🪐",
}
ThiefState.bullies = {} :: { [Model]: Bully }
ThiefState.tutorialFor = {} :: { [Player]: Model }
ThiefState.raidFor = {} :: { [Player]: number }

function ThiefState.pick(t: { string }): string
	return t[math.random(1, #t)]
end
-- Config.Bully.Christmas = naughty elves with a sack
function ThiefState.L(key: string): { string }
	local x = B.Christmas and B.XmasLines and B.XmasLines[key]
	return x or B.Lines[key]
end
function ThiefState.rootOf(m: Instance?): BasePart?
	return m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function ThiefState.torsoOf(m: Model): BasePart?
	return (m:FindFirstChild("UpperTorso") or ThiefState.rootOf(m)) :: BasePart?
end
function ThiefState.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
function ThiefState.logEvent(player: Player, name: string, value: number?)
	pcall(AnalyticsService.LogCustomEvent, AnalyticsService, player, name, value or 1)
end
function ThiefState.tell(player: Player?, text: string)
	if ThiefState.notify and player and player.Parent then
		ThiefState.notify:FireClient(player, text)
	end
end
function ThiefState.say(b: Bully, text: string, force: boolean?)
	if not b.model.Parent or (not force and os.clock() - b.lastSay < 1.4) then
		return
	end
	b.lastSay = os.clock()
	b.model:SetAttribute("Say", text .. "\t" .. string.format("%.3f", os.clock()))
end
function ThiefState.face(m: Model, mood: string)
	if ThiefState.Brain and ThiefState.Brain.DrawFace then
		pcall(ThiefState.Brain.DrawFace, m, mood)
	end
end
function ThiefState.tierOf(player: Player): number
	return math.clamp(player:GetAttribute("TreeTier") or 1, 1, #Config.Trees)
end
function ThiefState.trunkOf(plot: Model?): Trunk?
	if not plot then
		return nil
	end
	local c = plot:GetAttribute("Center")
	local r, base = plot:GetAttribute("TrunkRadius"), plot:GetAttribute("TrunkBottomY")
	if typeof(c) ~= "Vector3" or not (r and base) then
		return nil
	end
	return { c = Vector3.new(c.X, 0, c.Z), r = r, base = base }
end

return ThiefState
