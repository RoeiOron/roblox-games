--!strict
-- Shaking and Level / XP. The server decides everything: the client only says "shake".
--   Shake remote            1 manual shake (server cap Config.Shake.MaxPerSecond, extra shakes are ignored)
--   ToggleAuto remote       optional boolean; nothing = toggle. AUTO = Config.Shake.AutoPerSecond (FastAuto pass: Fast)
-- No shaking while standing on a launch pad (Zones.OnLaunchPad) or while the session flag "shakeBlocked" is true
-- (LaunchService sets it during a flight). Shake Zone (Zones.InShakeZone): Fizz and XP bonus from Formulas.
--
-- API
--   ShakeService.Shake(player, isAuto?) -> boolean     true when the shake counted
--   ShakeService.SetAuto(player, enabled)              session value "autoShake" is replicated to the client
--   ShakeService.IsAuto(player) -> boolean
--   ShakeService.BuildContext(player, profile, inShakeZone?) -> ctx   the Formulas ctx table for this player

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local Zones = require(ReplicatedStorage.Shared.logic.Zones)
local RateLimiter = require(script.Parent.Parent.net.RateLimiter)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local ShakeService = { Priority = 10 }

type Runtime = {
	auto: boolean,
	token: number, -- changes every time AUTO is switched on, so an old loop stops itself
	earned: number, -- Fizz from shakes not yet reported to telemetry
}

local runtime: { [Player]: Runtime } = {}
local limiter = RateLimiter.new(Config.Shake.MaxPerSecond) -- manual and AUTO shakes share the same cap

-- Helpers
local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

function ShakeService.BuildContext(player: Player, profile: any, inShakeZone: boolean?): any
	local petIds: { string } = {}
	for _, uid in ipairs(profile.equippedPets) do
		local pet = profile.pets[uid]
		if pet then
			table.insert(petIds, pet.id)
		end
	end
	local now = os.time()
	return {
		level = Formulas.LevelOf(profile.fizz, profile.rebirths),
		rebirths = profile.rebirths,
		bottleIndex = profile.equippedBottle,
		padIndex = profile.equippedPad or 1,
		wingsIndex = if type(profile.flight) == "table" then tonumber(profile.flight.wings) else nil,
		petBonusSum = Formulas.PetBonusSum(petIds),
		passes = MonetizationService.GetOwnedPasses(player),
		fizzBoost = (profile.boosts.fizz2x or 0) > now or MonetizationService.ServerBoostActive(), -- own boost or the server's
		winsBoost = (profile.boosts.wins2x or 0) > now,
		inGroup = StateService.GetSession(player, "inGroup") == true,
		inShakeZone = inShakeZone == true,
		worldId = profile.currentWorld,
	}
end

local function flushTelemetry(player: Player, balance: number?)
	local state = runtime[player]
	if not state or state.earned <= 0 then
		return
	end
	local amount = state.earned
	state.earned = 0
	local profile = DataService.Get(player)
	TelemetryService.LogEconomy(player, "Source", "Fizz", amount, balance or (profile and profile.fizz) or 0, "Shake")
end

-- Shake
function ShakeService.Shake(player: Player, isAuto: boolean?): boolean
	local state = runtime[player]
	local profile = DataService.Get(player)
	if not state or not profile then
		return false
	end
	if not limiter:Allow(player) then
		return false -- over the cap: silently ignored
	end
	local root = rootOf(player)
	if not root then
		return false
	end
	if Zones.OnLaunchPad(root.Position) or StateService.GetSession(player, "shakeBlocked") == true then
		return false
	end

	local context = ShakeService.BuildContext(player, profile, Zones.InShakeZone(root.Position))
	local fizz = Formulas.FizzPerShake(context)
	local xp = Formulas.XpPerShake(context)
	if fizz ~= fizz or fizz < 0 or fizz == math.huge then
		warn(`[ShakeService] Invalid Fizz per shake ({fizz}) for {player.Name}`)
		return false
	end

	local levelsGained, newLevel, totalShakes = 0, profile.level, 0
	local gained = 0
	DataService.Update(player, function(p)
		local before = p.fizz
		p.fizz = Formulas.ClampFizz(p.fizz, fizz, p.rebirths) -- the Fizz cap: only rebirths raise it
		gained = p.fizz - before
		p.totalFizzEarned += gained
		p.shakes += 1 -- a shake on a full bar still counts (XP, shakes), it just adds no Fizz
		-- no XP levels any more: level is the Fizz bar (Formulas.LevelOf), so there is no level-up toast either
		newLevel = p.level
		totalShakes = p.shakes
	end)

	state.earned += gained
	if totalShakes == 1 then
		TelemetryService.LogFunnel(player, "FirstShake")
	end
	if levelsGained > 0 then
		RemoteService.Fire(
			"Notify",
			player,
			fill(Config.Toasts.LevelUp, {
				level = Format.Comma(newLevel),
				power = Format.Mult(Formulas.Power(newLevel)),
			}),
			"LevelUp"
		)
		TelemetryService.LogCustom(player, "LevelUp", newLevel)
	end
	return true
end

-- AUTO
local function autoLoop(player: Player, state: Runtime, token: number)
	while state.auto and state.token == token and player.Parent == Players do
		ShakeService.Shake(player, true)
		local perSecond = Formulas.AutoShakesPerSecond({ FastAuto = MonetizationService.HasPass(player, "FastAuto") })
		task.wait(1 / perSecond)
	end
end

function ShakeService.SetAuto(player: Player, enabled: boolean)
	local state = runtime[player]
	if not state or state.auto == enabled then
		return
	end
	state.auto = enabled
	StateService.SetSession(player, "autoShake", enabled)
	if enabled then
		state.token += 1
		task.spawn(autoLoop, player, state, state.token)
	end
end

function ShakeService.IsAuto(player: Player): boolean
	local state = runtime[player]
	return state ~= nil and state.auto
end

-- Lifecycle
function ShakeService:Init() end

function ShakeService:Start()
	local function register(player: Player)
		runtime[player] = { auto = false, token = 0, earned = 0 }
	end
	Players.PlayerAdded:Connect(register)
	for _, player in ipairs(Players:GetPlayers()) do
		register(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		flushTelemetry(player)
		runtime[player] = nil
	end)

	DataService.OnLoaded(function(player)
		StateService.SetSession(player, "autoShake", false)
	end)

	RemoteService.Connect("Shake", function(player)
		ShakeService.Shake(player, false)
	end)

	RemoteService.Connect("ToggleAuto", function(player, wanted: any)
		if RemoteService.Is.Boolean(wanted) then
			ShakeService.SetAuto(player, wanted)
		elseif wanted == nil then
			ShakeService.SetAuto(player, not ShakeService.IsAuto(player))
		end
	end)

	-- Fizz earned by shaking is reported in batches (one analytics event per player per interval)
	task.spawn(function()
		while true do
			task.wait(Config.Shake.TelemetryFlushSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				flushTelemetry(player)
			end
		end
	end)
end

return ShakeService
