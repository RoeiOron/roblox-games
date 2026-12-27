--!strict
-- Builds one side of a pair of wings from parts.

local WingList = require(script.Parent.WingList)

local WingBuilder = {}

-- Building
local function newPart(
	parent: Instance,
	name: string,
	center: Vector3,
	size: Vector3,
	color: Color3,
	mirror: number,
	k: number
)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(math.max(size.X * k, 0.05), math.max(size.Y * k, 0.05), math.max(size.Z * k, 0.05))
	p.CFrame = CFrame.new(center.X * mirror * k, center.Y * k, center.Z * k)
	p.Color = color
	p.Material = Enum.Material.Plastic
	for _, face in ipairs({
		"TopSurface",
		"BottomSurface",
		"LeftSurface",
		"RightSurface",
		"FrontSurface",
		"BackSurface",
	}) do
		(p :: any)[face] = Enum.SurfaceType.Studs
	end
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = parent
	return p
end

function WingBuilder.buildSide(tier, sideName: string)
	local mirror = if sideName == "Right" then 1 else -1
	local k = tier.Scale
	local model = Instance.new("Model")
	model.Name = sideName

	local hinge = newPart(model, "Hinge", Vector3.zero, Vector3.new(0.3, 0.3, 0.3), tier.Edge, mirror, k)
	hinge.Transparency = 1

	-- Main plates + thick outer edge strips
	local y = 0
	for i, row in ipairs(WingList.ROWS) do
		local L, W, xin = row[1], row[2], row[3]
		local cy = y - L / 2
		local color = if tier.Extra == "rainbow" then WingList.RAINBOW[(i - 1) % #WingList.RAINBOW + 1] else tier.Main
		newPart(
			model,
			"Plate" .. i,
			Vector3.new(xin + W / 2, cy, 0),
			Vector3.new(W, L, WingList.THICK),
			color,
			mirror,
			k
		)
		newPart(
			model,
			"Edge" .. i,
			Vector3.new(xin + W - 0.07, cy, 0),
			Vector3.new(0.14, L, WingList.THICK + 0.08),
			tier.Edge,
			mirror,
			k
		)
		y -= L
	end
	local total = -y

	-- Rib along the wing + hinge knuckle
	newPart(
		model,
		"Rib",
		Vector3.new(0.36, -total * 0.45, 0.08),
		Vector3.new(0.12, total * 0.85, WingList.THICK + 0.04),
		tier.Rib,
		mirror,
		k
	)
	newPart(model, "Knuckle", Vector3.new(0.12, -0.12, 0), Vector3.new(0.34, 0.34, 0.36), tier.Edge, mirror, k)

	-- Tier details
	local extra = tier.Extra
	if extra == "tape" then
		newPart(
			model,
			"Tape1",
			Vector3.new(0.55, -1.4, 0),
			Vector3.new(1.1, 0.18, WingList.THICK + 0.04),
			WingList.rgb(235, 225, 200),
			mirror,
			k
		)
		newPart(
			model,
			"Tape2",
			Vector3.new(0.5, -2.6, 0),
			Vector3.new(0.95, 0.18, WingList.THICK + 0.04),
			WingList.rgb(235, 225, 200),
			mirror,
			k
		)
	elseif extra == "fold" then
		for i, yy in ipairs({ -1.0, -2.0, -3.0 }) do
			newPart(
				model,
				"Fold" .. i,
				Vector3.new(0.55, yy, 0),
				Vector3.new(1.0, 0.06, WingList.THICK + 0.03),
				WingList.rgb(200, 205, 215),
				mirror,
				k
			)
		end
	elseif extra == "planks" then
		for i, yy in ipairs({ -0.9, -1.8, -2.7, -3.4 }) do
			newPart(
				model,
				"Seam" .. i,
				Vector3.new(0.5, yy, 0),
				Vector3.new(1.0, 0.07, WingList.THICK + 0.03),
				WingList.rgb(110, 72, 40),
				mirror,
				k
			)
		end
	elseif extra == "rivets" then
		local yy = 0
		for i, row in ipairs(WingList.ROWS) do
			local L, W, xin = row[1], row[2], row[3]
			newPart(
				model,
				"RivetA" .. i,
				Vector3.new(xin + 0.18, yy - L / 2, -0.13),
				Vector3.new(0.1, 0.1, 0.06),
				WingList.rgb(95, 100, 115),
				mirror,
				k
			)
			newPart(
				model,
				"RivetB" .. i,
				Vector3.new(xin + W - 0.25, yy - L / 2, -0.13),
				Vector3.new(0.1, 0.1, 0.06),
				WingList.rgb(95, 100, 115),
				mirror,
				k
			)
			yy -= L
		end
		local line = newPart(
			model,
			"Glow",
			Vector3.new(0.9, -1.9, -0.12),
			Vector3.new(0.08, 2.4, 0.05),
			WingList.rgb(90, 200, 255),
			mirror,
			k
		)
		line.Material = Enum.Material.Neon
	elseif extra == "jet" then
		newPart(
			model,
			"Turbine",
			Vector3.new(0.75, -1.6, 0.3),
			Vector3.new(0.45, 0.9, 0.45),
			WingList.rgb(55, 60, 70),
			mirror,
			k
		)
		local glow = newPart(
			model,
			"Nozzle",
			Vector3.new(0.75, -2.1, 0.3),
			Vector3.new(0.3, 0.15, 0.3),
			WingList.rgb(255, 120, 40),
			mirror,
			k
		)
		glow.Material = Enum.Material.Neon
	elseif extra == "spikes" then
		local yy = 0
		for i, row in ipairs(WingList.ROWS) do
			local L, W, xin = row[1], row[2], row[3]
			if i % 2 == 0 then
				newPart(
					model,
					"Claw" .. i,
					Vector3.new(xin + W + 0.1, yy - L * 0.4, 0),
					Vector3.new(0.25, 0.18, 0.14),
					WingList.rgb(255, 170, 60),
					mirror,
					k
				)
			end
			yy -= L
		end
		for i, sy in ipairs({ -0.8, -1.8, -2.8 }) do
			newPart(
				model,
				"Spike" .. i,
				Vector3.new(0.36, sy, 0.18),
				Vector3.new(0.14, 0.22, 0.22),
				WingList.rgb(60, 20, 30),
				mirror,
				k
			)
		end
	end
	if extra == "bat" or extra == "vampire" then
		-- membrane "fingers" (glowing ribs fanning down) and a claw at every other row's outer end
		for i, yy in ipairs({ -0.9, -1.9, -2.9 }) do
			local rib = newPart(
				model,
				"Finger" .. i,
				Vector3.new(0.55 + i * 0.08, yy, 0.06),
				Vector3.new(0.08, 1.0, WingList.THICK + 0.05),
				tier.Finger or WingList.rgb(255, 140, 30),
				mirror,
				k
			)
			rib.Material = Enum.Material.Neon
		end
		local yy = 0
		for i, row in ipairs(WingList.ROWS) do
			local L, W, xin = row[1], row[2], row[3]
			if i % 2 == 1 then
				newPart(
					model,
					"Claw" .. i,
					Vector3.new(xin + W + 0.12, yy - L * 0.5, 0),
					Vector3.new(0.22, 0.16, 0.12),
					tier.Claw or WingList.rgb(230, 230, 240),
					mirror,
					k
				)
			end
			yy -= L
		end
	end
	if extra == "vampire" then
		-- the outer edge strips glow blood red
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("BasePart") and string.sub(child.Name, 1, 4) == "Edge" then
				child.Material = Enum.Material.Neon
			end
		end
	end
	if extra == "feathers" or extra == "rainbow" or extra == "palette" then
		local palette = tier.Palette
		local yy = 0
		for i, row in ipairs(WingList.ROWS) do
			local L, W, xin = row[1], row[2], row[3]
			if i >= 3 then
				local color = if extra == "feathers"
					then WingList.rgb(255, 255, 255)
					elseif extra == "palette" then palette[(i - 1) % #palette + 1]
					else WingList.RAINBOW[(i - 1) % #WingList.RAINBOW + 1]
				local feather = newPart(
					model,
					"Feather" .. i,
					Vector3.new(xin + W + 0.12, yy - L * 0.6, 0),
					Vector3.new(0.3, L * 0.55, WingList.THICK - 0.06),
					color,
					mirror,
					k
				)
				if tier.Glow then
					feather.Material = Enum.Material.Neon
				end
			end
			yy -= L
		end
		local tipColor = if extra == "feathers"
			then WingList.rgb(255, 255, 255)
			elseif extra == "palette" then palette[#palette]
			else WingList.RAINBOW[7]
		local tipFeather = newPart(
			model,
			"TipFeather",
			Vector3.new(0.33, -total - 0.25, 0),
			Vector3.new(0.24, 0.5, WingList.THICK - 0.06),
			tipColor,
			mirror,
			k
		)
		if tier.Glow then
			tipFeather.Material = Enum.Material.Neon
		end
	end

	-- Trail attachments (outer tip and the middle of the outer edge)
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0.3 * mirror * k, -total * k, 0)
	tip.Parent = hinge
	local mid = Instance.new("Attachment")
	mid.Name = "Mid"
	mid.Position = Vector3.new(0.9 * mirror * k, -total * 0.5 * k, 0)
	mid.Parent = hinge
	if extra == "vampire" then
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "VampireSparks"
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(WingList.rgb(255, 40, 70), WingList.rgb(140, 0, 30))
		sparks.LightEmission = 1
		sparks.Rate = 14
		sparks.Lifetime = NumberRange.new(0.8, 1.6)
		sparks.Speed = NumberRange.new(0.5, 2)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 * k), NumberSequenceKeypoint.new(1, 0) })
		sparks.Parent = mid
		local mist = Instance.new("ParticleEmitter")
		mist.Name = "VampireMist"
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(WingList.rgb(120, 0, 25), WingList.rgb(30, 0, 10))
		mist.LightEmission = 0.3
		mist.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		mist.Rate = 6
		mist.Lifetime = NumberRange.new(1.2, 2)
		mist.Speed = NumberRange.new(0.3, 1)
		mist.Acceleration = Vector3.new(0, -1.5, 0)
		mist.Size =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * k), NumberSequenceKeypoint.new(1, 1.6 * k) })
		mist.Parent = tip
		local glow = Instance.new("PointLight")
		glow.Name = "VampireGlow"
		glow.Color = WingList.rgb(255, 30, 60)
		glow.Range = 8
		glow.Brightness = 1.6
		glow.Parent = mid
	end
	local fx = tier.Fx
	if fx then
		if fx.Edge then -- the outer edge strips glow in the tier's colour
			for _, child in ipairs(model:GetChildren()) do
				if child:IsA("BasePart") and string.sub(child.Name, 1, 4) == "Edge" then
					child.Color = fx.Edge
					child.Material = Enum.Material.Neon
				end
			end
		end
		local textures = {
			sparkle = "rbxasset://textures/particles/sparkles_main.dds",
			fire = "rbxasset://textures/particles/fire_main.dds",
			smoke = "rbxasset://textures/particles/smoke_main.dds",
		}
		local s = fx.Sparks
		if s then
			local e = Instance.new("ParticleEmitter")
			e.Name = "WingSparks"
			e.Texture = textures[s.Texture or "sparkle"]
			if s.Rainbow then
				e.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, WingList.rgb(255, 70, 70)),
					ColorSequenceKeypoint.new(0.25, WingList.rgb(255, 220, 60)),
					ColorSequenceKeypoint.new(0.5, WingList.rgb(80, 220, 90)),
					ColorSequenceKeypoint.new(0.75, WingList.rgb(70, 150, 255)),
					ColorSequenceKeypoint.new(1, WingList.rgb(200, 90, 255)),
				})
			elseif s.Stars then
				e.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, WingList.rgb(255, 255, 255)),
					ColorSequenceKeypoint.new(0.4, WingList.rgb(255, 130, 230)),
					ColorSequenceKeypoint.new(0.7, WingList.rgb(120, 220, 255)),
					ColorSequenceKeypoint.new(1, WingList.rgb(255, 250, 170)),
				})
			else
				e.Color = ColorSequence.new(s.Colors[1], s.Colors[2])
			end
			e.LightEmission = 1
			e.Rate = math.floor(s.Rate * 1.3)
			e.Lifetime = NumberRange.new(s.Life[1], s.Life[2])
			e.Speed = NumberRange.new(s.Speed[1], s.Speed[2])
			e.SpreadAngle = Vector2.new(180, 180)
			e.Acceleration = s.Accel or Vector3.zero
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-90, 90)
			e.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, s.Size * k * 1.4),
				NumberSequenceKeypoint.new(0.3, s.Size * k * 1.55),
				NumberSequenceKeypoint.new(1, 0),
			}) -- x1.4: readable across the lobby
			e.Parent = mid
		end
		local m = fx.Mist
		if m then
			local e = Instance.new("ParticleEmitter")
			e.Name = "WingAura"
			e.Texture = textures.smoke
			e.Color = ColorSequence.new(m.Colors[1], m.Colors[2])
			e.LightEmission = m.Emission or 0.3
			e.Transparency =
				NumberSequence.new({ NumberSequenceKeypoint.new(0, m.Alpha or 0.6), NumberSequenceKeypoint.new(1, 1) })
			e.Rate = m.Rate
			e.Lifetime = NumberRange.new(1.2, 2)
			e.Speed = NumberRange.new(0.3, 1)
			e.Acceleration = m.Accel or Vector3.zero
			e.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, m.Size[1] * k * 1.3),
				NumberSequenceKeypoint.new(1, m.Size[2] * k * 1.3),
			})
			e.Parent = tip
		end
		if fx.Fire then -- real flames on the outer tip
			local anchor = model:FindFirstChild("TipFeather") or hinge
			local fire = Instance.new("Fire")
			fire.Name = "WingFire"
			fire.Color = fx.Fire.Color
			fire.SecondaryColor = fx.Fire.Secondary
			fire.Size = 2
			fire.Heat = 6
			fire.Parent = anchor
		end
		if fx.Light then
			local light = Instance.new("PointLight")
			light.Name = "WingGlow"
			light.Color = fx.Light.Color
			light.Range = fx.Light.Range
			light.Brightness = fx.Light.Brightness
			light.Parent = mid
		end
	end

	-- Weld everything to the hinge
	model.PrimaryPart = hinge
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and child ~= hinge then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hinge
			weld.Part1 = child
			weld.Parent = child
		end
	end
	return model
end

return WingBuilder
