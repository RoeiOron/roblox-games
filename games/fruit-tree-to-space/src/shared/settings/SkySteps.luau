--!strict
-- Steps you can place in the air.

local Replant = require(script.Parent.Replant)

local SkySteps = {}

-- SKY STEPS (Seed Shop perk; LocalScript SkySteps + SkyStepsService): press Jump while you're in
-- the air and a block pops up under your feet (you jump off it). Blocks only stand a few seconds, never go into a
-- floor you haven't unlocked, and are off at the World Tree during a Fruit Rush (fair climbing).
SkySteps.SkySteps = {
	Size = Vector3.new(6, 1.2, 6),
	Life = 3, -- seconds a block stands (then it fades)
	Cooldown = 0.3, -- seconds between blocks
	MaxAlive = 8,
	MaxAboveFloor = 600, -- studs above the floor you're on
	RushRadius = 160, -- no blocks this close to the World Tree while a Fruit Rush is live
}
function SkySteps.SkyStepColor(lookKey: string?, n: number): Color3
	if lookKey == "Rainbow" then
		return Color3.fromHSV((n * 0.11) % 1, 0.6, 1)
	end
	local look = Replant.LookByKey(lookKey)
	return look and look.Color or Color3.fromRGB(110, 205, 255)
end
-- Robux extras. SUPER STEPS (pass SuperSteps): bigger blocks that stand longer and bounce you
-- higher. Block STYLES (one pass each): Robux-only looks. Data key StepStyle = the style you picked
-- ("" = not picked yet, "Default" = your tree look's color).
SkySteps.SkySteps.Super = { Size = Vector3.new(9, 1.2, 9), Life = 6, Bounce = 1.35 }
SkySteps.SkyStepStyles = {
	{
		Key = "Rainbow",
		Pass = "StepsRainbow",
		Icon = "🌈",
		Name = "Rainbow Steps",
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 120, 200),
		Desc = "Every block a new color, glowing",
	},
	{
		Key = "Lava",
		Pass = "StepsLava",
		Icon = "🔥",
		Name = "Lava Steps",
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 90, 20),
		Fire = true,
		Desc = "Hot glowing blocks on fire",
	},
	{
		Key = "Galaxy",
		Pass = "StepsGalaxy",
		Icon = "🌌",
		Name = "Galaxy Steps",
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(110, 50, 210),
		Sparkle = true,
		Desc = "Space blocks full of stars",
	},
	{
		Key = "Cloud",
		Pass = "StepsCloud",
		Icon = "☁️",
		Name = "Cloud Steps",
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(250, 252, 255),
		Puffs = true,
		Desc = "Walk on fluffy clouds",
	},
}
function SkySteps.StepStyleByKey(key: string?)
	for _, s in SkySteps.SkyStepStyles do
		if s.Key == key then
			return s
		end
	end
	return nil
end
-- a block's color + material (+ its style): the style you picked, else your tree look's color
function SkySteps.SkyStepLook(lookKey: string?, styleKey: string?, n: number): (Color3, Enum.Material, any)
	local st = SkySteps.StepStyleByKey(styleKey)
	if st then
		if st.Key == "Rainbow" then
			return Color3.fromHSV((n * 0.11) % 1, 0.65, 1), st.Material, st
		elseif st.Key == "Lava" then
			return (n % 2 == 0) and Color3.fromRGB(255, 70, 20) or Color3.fromRGB(255, 135, 25), st.Material, st
		elseif st.Key == "Galaxy" then
			return (n % 2 == 0) and Color3.fromRGB(125, 55, 225) or Color3.fromRGB(80, 30, 170), st.Material, st
		end
		return st.Color, st.Material, st
	end
	return SkySteps.SkyStepColor(lookKey, n), Enum.Material.SmoothPlastic, nil
end

return SkySteps
