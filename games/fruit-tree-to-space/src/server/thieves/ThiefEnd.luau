--!strict
-- How it ends: knocked out, or away with the fruit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local FruitService = require(script.Parent.Parent.fruit.FruitService)
local B = Config.Bully

local ThiefState = require(script.Parent.ThiefState)
type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
type Bully = ThiefState.Bully

local ThiefClimbing = require(script.Parent.ThiefClimbing)

local ThiefEnd = {}

-- the end: K.O. (flies off, the basket bursts) / escape (the fruit is gone) / leave; a poof
function ThiefEnd.finish(b: Bully, why: string)
	if b.done then
		return
	end
	b.done = true
	ThiefState.bullies[b.model] = nil
	ThiefClimbing.releaseFruit(b)
	local owner = b.target
	if ThiefState.tutorialFor[owner] == b.model then
		ThiefState.tutorialFor[owner] = nil
	end
	if b.mode == "Raid" then
		ThiefState.raidFor[owner] = math.max(0, (ThiefState.raidFor[owner] or 1) - 1)
	end
	if b.mode == "Tutorial" and owner.Parent then
		DataService.ListAdd(owner, "SeenHints", "TreeBully")
	end
	local m = b.model
	if why == "Escape" then
		local n = #b.stolen
		if n > 0 and owner.Parent then
			owner:SetAttribute("ThiefGotAway", (owner:GetAttribute("ThiefGotAway") or 0) + n)
			ThiefState.tell(owner, string.format("😭 The %s got away with %d fruit!", b.name, n))
			ThiefState.logEvent(owner, "Thief_Escaped", n)
		end
	elseif why ~= "KO" then
		ThiefState.say(b, ThiefState.pick(ThiefState.L("Leave")), true)
		ThiefState.logEvent(owner, b.mode == "Tutorial" and "Bully_TutorialLeft" or "Bully_TrollLeft")
	end
	if why ~= "KO" then
		ThiefClimbing.stopClimb(b)
	end
	task.delay(why == "KO" and 2.8 or 1.2, function()
		local t = m.Parent and ThiefState.torsoOf(m)
		if t and ThiefState.fx then
			ThiefState.fx:FireAllClients("Poof", t.Position, false)
		end
		m:Destroy()
	end)
end

local function ko(b: Bully, by: Player?)
	if b.done then
		return
	end
	local m = b.model
	m:SetAttribute("KO", true)
	ThiefClimbing.stopClimb(b)
	local t = ThiefState.torsoOf(m)
	ThiefState.face(m, "KO")
	ThiefState.say(b, ThiefState.pick(ThiefState.L("KO")), true)
	local fromRoot = by and ThiefState.rootOf(by.Character)
	local dir = Vector3.new(0, 0, 1)
	if t and fromRoot then
		local f = ThiefState.flat(t.Position - fromRoot.Position)
		if f.Magnitude > 0.1 then
			dir = f.Unit
		end
	end
	ThiefState.R.Ragdoll(m, dir * 75 + Vector3.new(0, 65, 0), t)
	if ThiefState.fx and t then
		ThiefState.fx:FireAllClients("Hit", t.Position, dir, by and by.UserId or 0, true)
	end
	-- the basket bursts: the fruit falls back for the tree's owner
	local n = #b.stolen
	if n > 0 and b.plot and t then
		FruitService.Spill(b.plot, b.stolen, t.Position)
	end
	b.stolen = {}
	-- a bonus for the K.O. (raids + tutorial)
	local owner = b.target
	if b.mode ~= "Troll" and by and by.Parent and DataService.IsLoaded(by) then
		local tier = DataService.Get(owner, "TreeTier") or 1
		local level = DataService.Get(owner, "TreeLevel") or 1
		local coins = math.floor(
			Config.FruitBaseValue(math.max(tier, 1), level)
					* Config.Dive.AvgKg
					* B.BonusFruits
					* Config.SellMultiplier(by)
				+ 0.5
		)
		if coins > 0 then
			DataService.Add(by, "Coins", coins)
		end
		ThiefState.tell(
			by,
			string.format(
				"👊 K.O.! %s+$%s",
				n > 0 and string.format("Your %d fruit fell back down! ", n) or "",
				Config.Abbrev(coins)
			)
		)
		if by ~= owner then
			ThiefState.tell(owner, string.format("👊 %s knocked out the thief!", by.DisplayName))
		end
	elseif by then
		ThiefState.tell(by, "👊 K.O.!")
		if by ~= owner then
			ThiefState.tell(owner, "👊 K.O.! You beat the bully!")
		end
	end
	ThiefState.logEvent(
		owner,
		b.mode == "Tutorial" and "Bully_TutorialKO" or (b.mode == "Raid" and "Thief_Killed" or "Bully_TrollKO")
	)
	if b.mode == "Tutorial" then
		task.delay(4, function()
			ThiefState.tell(owner, "🤸 Tip: tap 🤸 (or press R) to ragdoll yourself. Big falls pay money! 💰")
		end)
	end
	ThiefEnd.finish(b, "KO")
end

-- RagdollService asks before knocking a thief over: true = he shrugs it off
function ThiefEnd.resist(m: Model, impulse: Vector3?): boolean
	local b = ThiefState.bullies[m]
	if not b or b.done then
		return false
	end
	local now = os.clock()
	if now - b.poiseT > B.PoiseWindow then
		b.poise = 0
	end
	b.poiseT = now
	local mag = impulse and impulse.Magnitude or 30
	b.poise += mag / 60
	if b.poise < B.Poise then
		if mag > 45 then
			ThiefState.say(b, ThiefState.pick(ThiefState.L("Shrug")))
		end
		return true
	end
	-- down he goes (off the tree too)
	b.poise = 0
	ThiefClimbing.releaseFruit(b)
	ThiefClimbing.stopClimb(b)
	b.down = true
	return false
end

-- RagdollService routes the thief's events here
function ThiefEnd.onBoss(kind: string, m: Model, player: Player?, _info: any)
	local b = ThiefState.bullies[m]
	if not b or b.done then
		return
	end
	if kind == "BossKO" or kind == "Dead" then
		ko(b, player)
	elseif kind == "Hit" then
		b.hits += 1
		if b.hits == 1 and b.mode == "Tutorial" then
			ThiefState.logEvent(b.target, "Bully_TutorialFirstHit")
		end
		b.shoved = true
		if math.random() < 0.45 then
			ThiefState.say(b, ThiefState.pick(ThiefState.L("Hit")))
		end
	elseif kind == "Down" then
		b.down = true
		ThiefClimbing.stopClimb(b)
		ThiefState.face(m, "KO")
	elseif kind == "Up" then
		b.down = false
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = B.WalkSpeed
		end
		ThiefState.face(m, "Angry")
		ThiefState.say(
			b,
			ThiefState.pick(b.mode == "Troll" and ThiefState.L("TrollTaunt") or ThiefState.L("Taunt")),
			true
		)
	elseif kind == "Grabbed" then
		ThiefState.say(b, "Put me DOWN! 😡", true)
	end
end

return ThiefEnd
