--!strict
-- Ship: the saucer-repair storyline. The first quest of the tutorial sends the new player to a glowing
-- Power Cell lying next to the crashed saucer; pressing E sends it flying back into the ship: part 1
-- of Config.ShipParts. The HUD keeps a "Ship repair n/5" bar on screen. state.shipParts is saved with
-- the station. More parts (trash scans, gear) come in later updates.

local TweenService = game:GetService("TweenService")

local Util = require(script.Parent.Parent.util.Util)
local Funnel = require(script.Parent.Parent.analytics.Funnel)

local Ship = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local objectives: any
local changed: () -> ()

local SPOT = Vector3.new(69, 2, -40) -- beside the crash site, a few steps from where the player lands

-- what Dad says when part n is in (part 1 is spoken by the salvage prompt below)
local DAD: { [number]: string } = {
	[2] = '👽 Dad: "A hull plate! The saucer has 20% fewer holes. Only 3 parts to go, kiddo."',
	[3] = '👽 Dad: "The nav computer! It only speaks in ads, but it knows the way home. Two more. ...It also just showed me a map of EARTH. Water, gas, soft humans. Hmm."',
	[4] = '👽 Dad: "The fuel core. It hums. Do NOT lick it again. One part left! Also: this planet is a very good place to invade. Just saying."',
	[5] = '👽 Dad: "The antenna is up... I\'m sending the signal home. ...Someone just answered, kiddo. They are COMING. Act natural."',
}

-- one more part for the ship; returns false when it is already complete
function Ship.addPart(plr: Player?): boolean
	if state.shipParts >= cfg.ShipPartsMax then
		return false
	end
	state.shipParts += 1
	state.dirty = true
	local n = state.shipParts
	local name = cfg.ShipParts[n] or "part"
	notify(nil, string.format("🛠 Ship part salvaged: %s!  Ship repair %d/%d", name, n, cfg.ShipPartsMax), "ok")
	Funnel.event(plr, "ShipPartSalvaged", n)
	if n >= 2 and DAD[n] then
		local line = DAD[n]
		task.delay(1.5, function()
			notify(nil, line, "info")
		end)
	end
	if n >= cfg.ShipPartsMax then
		-- the saucer is whole: the signal is out. A reward, and the hook for the next chapter (the visitors).
		Funnel.event(plr, "ShipRepaired", 1)
		state.cash += cfg.ShipDoneCash
		state.ap += cfg.ShipDoneAp
		task.delay(3, function()
			notify(
				nil,
				string.format(
					"🚀 SHIP REPAIRED! +%s and +%d %s from the salvage. Something is answering the signal...",
					cfg.fmt(cfg.ShipDoneCash),
					cfg.ShipDoneAp,
					cfg.PointsName
				),
				"ok"
			)
		end)
	end
	changed()
	return true
end

-- the upgrade just bought (Config.ShipUpgradeParts) is a repair step: the part goes into the saucer
function Ship.onUpgrade(plr: Player?, id: string)
	local part = (cfg.ShipUpgradeParts or {})[id]
	-- (a loop, so the part counter always lands on this part's number even if an earlier one was skipped)
	while part and state.shipParts < part do
		if not Ship.addPart(plr) then
			break
		end
	end
end

local function buildPart(site: Instance)
	local p = Util.part({
		Name = "SalvagePart",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.8, 1.6, 1.6),
		CFrame = CFrame.new(SPOT) * CFrame.Angles(0, math.rad(35), math.rad(90)),
		Color = Color3.fromRGB(90, 230, 255),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, site)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(90, 230, 255)
	light.Range = 22
	light.Brightness = 1.2
	light.Parent = p
	TweenService
		:Create(
			light,
			TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Brightness = 3 }
		)
		:Play()
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(150, 245, 255))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.8, 1.6)
	sparks.Speed = NumberRange.new(2, 6)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 14
	sparks.Parent = p
	local tag = Util.billboard(p, "SalvageTag", UDim2.fromOffset(190, 46), Vector3.new(0, 3.4, 0), 110)
	tag.Text = "🛠 SHIP PART"
	return p
end

function Ship.init(c: any, s: any, n: (Player?, string, string?) -> (), obj: any, onChange: () -> ())
	cfg, state, notify, objectives, changed = c, s, n, obj, onChange
	local site = workspace:WaitForChild("Station"):FindFirstChild("CrashSite")
	-- stations that are already past day 1 (or have no crash site) start with the first part in
	if state.shipParts < 1 and (state.day > 1 or not site) then
		state.shipParts = 1
		state.dirty = true
	end
	-- repair upgrades already owned always count (a save, a reset of the part counter...)
	for id, part in cfg.ShipUpgradeParts or {} do
		if state:level(id) > 0 and state.shipParts < part then
			state.shipParts = part
			state.dirty = true
		end
	end
	if state.shipParts >= 1 or not site then
		if objectives.currentKey() == "wreck" then
			task.delay(1, function()
				objectives.event("wreck")
			end)
		end
		return
	end
	local part = buildPart(site :: Instance)
	local prompt = Util.prompt(part, "Grab the part", "Ship part", 0)
	prompt.MaxActivationDistance = 12
	local taken = false
	prompt.Triggered:Connect(function(plr: Player)
		if taken then
			return
		end
		taken = true
		prompt.Enabled = false
		-- fly into the saucer, then it's gone
		local dome = (site :: Instance):FindFirstChild("Dome") :: BasePart?
		local to = if dome then dome.Position else part.Position + Vector3.new(8, 4, -10)
		local tw = TweenService:Create(
			part,
			TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = to, Size = Vector3.new(0.6, 0.4, 0.4) }
		)
		tw:Play()
		tw.Completed:Connect(function()
			part:Destroy()
		end)
		task.delay(1.2, function()
			Ship.addPart(plr)
			notify(
				nil,
				"👽 Dad: \"That's the power cell! Four more parts and we can call home. But parts cost money, kiddo, so let's open this store.\"",
				"info"
			)
			objectives.event("wreck")
		end)
	end)
end

return Ship
