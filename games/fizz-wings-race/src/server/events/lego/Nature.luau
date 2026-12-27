--!strict
-- Trees and rocks.

export type TreeOpts = { Scale: number?, Leaf: Color3?, Trunk: Color3?, Branch: boolean?, Seed: number? }

export type RockOpts = { Scale: number?, Color: Color3?, Seed: number? }

local Bricks = require(script.Parent.Bricks)

local Nature = {}

-- The +1 Fat tree: a wide foot, a two-block trunk with a slight lean, a side branch, a big
-- pixel-rounded canopy on top and a smaller one on the branch.
function Nature.Tree(parent: Instance, at: Vector3 | CFrame, opts: TreeOpts?): Model
	local o: TreeOpts = opts or {}
	local s = o.Scale or 1
	local leaf = o.Leaf or Bricks.P.Leaf
	local trunk = o.Trunk or Bricks.P.Trunk
	local cf = Bricks.toCF(at)
	local rng = Random.new(o.Seed or Bricks.seedOf(cf.Position))
	local model = Bricks.newModel(nil, "Tree")
	Bricks.Deco(
		model,
		{
			Name = "Foot",
			Size = Vector3.new(4, 3, 4) * s,
			CFrame = cf * CFrame.new(0, 1.5 * s, 0),
			Color = trunk,
			CanCollide = true,
		}
	)
	local lean = math.rad(rng:NextNumber(-6, 6))
	local t1 = cf * CFrame.new(0, 3 * s, 0) * CFrame.Angles(0, 0, lean)
	Bricks.Deco(
		model,
		{
			Name = "Trunk",
			Size = Vector3.new(2.6, 8, 2.6) * s,
			CFrame = t1 * CFrame.new(0, 4 * s, 0),
			Color = trunk,
			CanCollide = true,
		}
	)
	local t2 = t1 * CFrame.new(0, 8 * s, 0) * CFrame.Angles(0, 0, -lean * 1.5)
	Bricks.Deco(
		model,
		{
			Name = "Trunk",
			Size = Vector3.new(2.2, 7, 2.2) * s,
			CFrame = t2 * CFrame.new(0, 3.5 * s, 0),
			Color = Bricks.shade(trunk, -0.1),
		}
	)
	local topCF = t2 * CFrame.new(0, 7 * s, 0)
	Bricks.RoundBox(
		model,
		CFrame.new((topCF * CFrame.new(0, 4.5 * s, 0)).Position)
			* (cf - cf.Position)
			* CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0),
		Vector3.new(14, 10, 12) * s,
		leaf,
		s,
		"Leaves"
	)
	if o.Branch ~= false then
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local b0 = t1 * CFrame.new(0, 6 * s, 0) * CFrame.Angles(0, 0, side * math.rad(-40))
		Bricks.Deco(
			model,
			{
				Name = "Branch",
				Size = Vector3.new(1.8, 8, 1.8) * s,
				CFrame = b0 * CFrame.new(0, 4 * s, 0),
				Color = trunk,
			}
		)
		local bTop = (b0 * CFrame.new(0, 8.5 * s, 0)).Position
		Bricks.RoundBox(
			model,
			CFrame.new(bTop)
				* (cf - cf.Position)
				* CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), rng:NextNumber(0, 1), math.rad(side * 10)),
			Vector3.new(9, 7, 8) * s,
			Bricks.shade(leaf, -0.06),
			s,
			"Leaves"
		)
	end
	model.Parent = parent
	return model
end

-- A stepped pile of stone blocks
function Nature.Rock(parent: Instance, at: Vector3 | CFrame, opts: RockOpts?): Model
	local o: RockOpts = opts or {}
	local s = o.Scale or 1
	local c = o.Color or Bricks.P.StoneA
	local cf = Bricks.toCF(at)
	local rng = Random.new(o.Seed or Bricks.seedOf(cf.Position))
	local model = Bricks.newModel(nil, "Rock")
	Bricks.RoundBox(model, cf * CFrame.new(0, 2 * s, 0), Vector3.new(10, 4, 8) * s, c, 0.5 * s, "Stone")
	Bricks.RoundBox(
		model,
		cf * CFrame.new(-1 * s, 5.5 * s, 0.5 * s) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0),
		Vector3.new(7, 3, 6) * s,
		Bricks.shade(c, 0.1),
		0.5 * s,
		"Stone"
	)
	Bricks.Deco(
		model,
		{
			Name = "Stone",
			Size = Vector3.new(4, 2, 4) * s,
			CFrame = cf * CFrame.new(-0.5 * s, 8 * s, 0.5 * s),
			Color = Bricks.shade(c, 0.18),
			CanCollide = true,
		}
	)
	Bricks.Deco(
		model,
		{
			Name = "Stone",
			Size = Vector3.new(4, 3, 4) * s,
			CFrame = cf * CFrame.new(6 * s, 1.5 * s, 3 * s) * CFrame.Angles(0, rng:NextNumber(0, 1), 0),
			Color = Bricks.shade(c, -0.1),
			CanCollide = true,
		}
	)
	model.Parent = parent
	return model
end

return Nature
