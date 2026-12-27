--!strict
-- A pile of goo on the floor.

local Util = require(script.Parent.Parent.util.Util)

local GooState = require(script.Parent.GooState)

local GooPiles = {}

function GooPiles.spawnGoo(at: Vector3)
	if #GooState.goo >= GooState.cfg.MaxGoo then
		return
	end
	-- a flat, glossy, irregular puddle: one thin disc plus a few overlapping blobs and splash drops around it
	local GOO = Color3.fromRGB(95, 230, 60)
	local r = GooState.rng:NextNumber(2.4, 3.4)
	local flat = CFrame.new(at.X, at.Y - 0.05, at.Z) * CFrame.Angles(0, GooState.rng:NextNumber(0, math.pi * 2), 0)
	local function disc(size: number, offset: Vector3, h: number, name: string, parent: Instance?): Part
		return Util.part({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h, size, size * GooState.rng:NextNumber(0.75, 1)),
			CFrame = flat * CFrame.new(offset) * CFrame.Angles(0, 0, math.rad(90)),
			Color = GOO,
			Material = Enum.Material.Glass,
			Reflectance = 0.25,
			Transparency = 0.2,
			CanCollide = false,
			CanTouch = false,
		}, parent)
	end
	local puddle = disc(r, Vector3.zero, 0.06, "Goo", nil)
	for _ = 1, GooState.rng:NextInteger(3, 5) do
		local a = GooState.rng:NextNumber(0, math.pi * 2)
		local d = r * GooState.rng:NextNumber(0.25, 0.45)
		local b = disc(
			r * GooState.rng:NextNumber(0.35, 0.6),
			Vector3.new(math.cos(a) * d, 0.005, math.sin(a) * d),
			0.055,
			"Blob",
			puddle
		)
		b.CanQuery = false
	end
	for _ = 1, GooState.rng:NextInteger(2, 4) do
		local a = GooState.rng:NextNumber(0, math.pi * 2)
		local d = r * GooState.rng:NextNumber(0.62, 0.85)
		local b = disc(
			GooState.rng:NextNumber(0.2, 0.45),
			Vector3.new(math.cos(a) * d, 0, math.sin(a) * d),
			0.05,
			"Drop",
			puddle
		)
		b.CanQuery = false
	end
	puddle.Parent = GooState.folder
	table.insert(GooState.goo, puddle)
	-- a gross puke sound as it splats down
	local splat = Instance.new("Sound")
	splat.SoundId = "rbxassetid://" .. tostring(GooState.cfg.Sfx.Puke)
	splat.Volume = 0.8
	splat.RollOffMaxDistance = 60
	splat.Parent = puddle
	splat:Play()
	splat.Ended:Once(function()
		splat:Destroy()
	end)
	Util.prompt(puddle, "Scrub goo", "Alien goo", 1.2).Triggered:Connect(function(plr)
		if not puddle.Parent or not GooState.hasMop(plr) then
			return
		end
		local i = table.find(GooState.goo, puddle)
		if i then
			table.remove(GooState.goo, i)
		end
		puddle:Destroy()
		GooState.notify(plr, "Goo cleaned", "ok")
		Util.tidy(plr)
	end)
end

return GooPiles
