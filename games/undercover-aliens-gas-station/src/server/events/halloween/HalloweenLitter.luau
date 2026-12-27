--!strict
-- HalloweenLitter: costume junk the customers leave behind at night. Called from Server.Mess when the event is on.
-- make(m, base, part, rng) builds one piece into model m and returns the part that carries the prompt.
local L = {}
type PartFn = (Model, string, Vector3, CFrame, Color3, Enum.Material, Enum.PartType?, { [string]: any }?) -> Part
function L.make(m: Model, base: CFrame, part: PartFn, rng: Random): BasePart
	local k = rng:NextInteger(1, 6)
	local UP = CFrame.Angles(0, 0, math.pi / 2)
	if k == 1 then
		-- plastic vampire fangs
		local main = part(
			m,
			"FangBase",
			Vector3.new(0.9, 0.12, 0.35),
			base * CFrame.new(0, 0.1, 0),
			Color3.fromRGB(190, 40, 60),
			Enum.Material.SmoothPlastic
		)
		part(
			m,
			"Fang",
			Vector3.new(0.14, 0.4, 0.14),
			base * CFrame.new(-0.28, 0.3, 0),
			Color3.fromRGB(250, 250, 245),
			Enum.Material.SmoothPlastic
		)
		part(
			m,
			"Fang",
			Vector3.new(0.14, 0.4, 0.14),
			base * CFrame.new(0.28, 0.3, 0),
			Color3.fromRGB(250, 250, 245),
			Enum.Material.SmoothPlastic
		)
		return main
	elseif k == 2 then
		-- fallen witch hat
		local main = part(
			m,
			"Brim",
			Vector3.new(0.08, 1.3, 1.3),
			base * CFrame.new(0, 0.05, 0) * UP,
			Color3.fromRGB(25, 20, 35),
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
		part(
			m,
			"Cone",
			Vector3.new(0.7, 0.8, 0.8),
			base * CFrame.new(0, 0.4, 0) * UP,
			Color3.fromRGB(25, 20, 35),
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
		part(
			m,
			"Band",
			Vector3.new(0.12, 0.84, 0.84),
			base * CFrame.new(0, 0.2, 0) * UP,
			Color3.fromRGB(240, 120, 20),
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
		return main
	elseif k == 3 then
		-- googly eyeball
		local main = part(
			m,
			"Eye",
			Vector3.new(0.7, 0.7, 0.7),
			base * CFrame.new(0, 0.35, 0),
			Color3.fromRGB(250, 250, 250),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		part(
			m,
			"Pupil",
			Vector3.new(0.3, 0.3, 0.3),
			base * CFrame.new(0.12, 0.45, -0.28),
			Color3.fromRGB(10, 10, 10),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		return main
	elseif k == 4 then
		-- rubber bone
		local main = part(
			m,
			"Bone",
			Vector3.new(1.0, 0.18, 0.18),
			base * CFrame.new(0, 0.1, 0),
			Color3.fromRGB(240, 235, 215),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		for _, sx in { -0.5, 0.5 } do
			part(
				m,
				"Knob",
				Vector3.new(0.26, 0.26, 0.26),
				base * CFrame.new(sx, 0.1, 0.1),
				Color3.fromRGB(240, 235, 215),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
			part(
				m,
				"Knob",
				Vector3.new(0.26, 0.26, 0.26),
				base * CFrame.new(sx, 0.1, -0.1),
				Color3.fromRGB(240, 235, 215),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
		end
		return main
	elseif k == 5 then
		-- empty plastic pumpkin bucket
		local main = part(
			m,
			"Pail",
			Vector3.new(0.9, 0.7, 0.9),
			base * CFrame.new(0, 0.35, 0),
			Color3.fromRGB(245, 125, 20),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		part(
			m,
			"Stem",
			Vector3.new(0.18, 0.2, 0.18),
			base * CFrame.new(0, 0.75, 0),
			Color3.fromRGB(70, 120, 40),
			Enum.Material.SmoothPlastic
		)
		return main
	else
		-- twisted candy wrapper
		local main = part(
			m,
			"Candy",
			Vector3.new(0.55, 0.22, 0.22),
			base * CFrame.new(0, 0.12, 0),
			Color3.fromRGB(150, 60, 180),
			Enum.Material.Foil,
			Enum.PartType.Cylinder
		)
		part(
			m,
			"TwistA",
			Vector3.new(0.25, 0.3, 0.05),
			base * CFrame.new(0.4, 0.12, 0),
			Color3.fromRGB(240, 120, 30),
			Enum.Material.Foil
		)
		part(
			m,
			"TwistB",
			Vector3.new(0.25, 0.3, 0.05),
			base * CFrame.new(-0.4, 0.12, 0),
			Color3.fromRGB(240, 120, 30),
			Enum.Material.Foil
		)
		return main
	end
end
return L
