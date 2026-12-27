--!strict
-- A high ARRIVAL TOWER in every tier hub (Config.Flight.Worlds.<id>.Tower { X, Z, Top, Size, Board }). You arrive standing
-- on its deck (World.Arrive: tier gate, UP pad, back from a level) looking into the hub, walk off the diving board (-Z) and open
-- your wings, instead of being dropped from the air. Lego deck + rock column to the floor + railings on three sides + a diving
-- board with neon arrows + a "JUMP OFF" sign. Deck, column, rails and board are solid.
-- Run (Command Bar, Edit): require(script.Parent.HubTowers).Build()   (safe to re-run; CaveBuilder.BuildWorld rebuilds
-- the hub without it, so run this after it)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local P = K.Palette

local HubTowers = {}

local WHITE = Color3.fromRGB(250, 250, 250)
local CELL = 8 -- column block height

local function buildTower(parent: Instance, world: any): Model
	local t = world.Tower
	local theme = F.Caves.Themes[world.Theme] or {}
	local rock: { Color3 } = theme.Rock or { P.StoneA, P.StoneB }
	local accent: Color3 = (world.Platforms[1] and world.Platforms[1].Color) or Color3.fromRGB(90, 220, 255)
	local m = Instance.new("Model")
	m.Name = "ArrivalTower"
	local x, z, top, S = t.X, t.Z, t.Top, t.Size
	-- deck
	K.Part(
		m,
		{ Name = "Deck", Size = Vector3.new(S, 3, S), CFrame = CFrame.new(x, top - 1.5, z), Color = rock[3] or rock[1] }
	)
	K.Part(
		m,
		{
			Name = "DeckUnder",
			Size = Vector3.new(S - 6, 2, S - 6),
			CFrame = CFrame.new(x, top - 4, z),
			Color = rock[2] or rock[1],
		}
	)
	for s = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Trim",
				Size = Vector3.new(S + 0.4, 0.8, 1),
				CFrame = CFrame.new(x, top - 0.4, z + s * S / 2),
				Color = accent,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "Trim",
				Size = Vector3.new(1, 0.8, S + 0.4),
				CFrame = CFrame.new(x + s * S / 2, top - 0.4, z),
				Color = accent,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	-- column down to the cave floor (stacked Lego blocks, alternating rock colours)
	local y = world.FloorY - CELL
	local j = 0
	while y < top - 5 do
		local h = math.min(CELL, top - 5 - y)
		local w = 14 + (if j % 3 == 0 then 4 else 0)
		K.Part(
			m,
			{
				Name = "Column",
				Size = Vector3.new(w, h, w),
				CFrame = CFrame.new(x, y + h / 2, z),
				Color = rock[(j % #rock) + 1],
				CastShadow = false,
			}
		)
		y += h
		j += 1
	end
	-- railings on the east, west and south edges (the north edge is open: the diving board)
	local railH = 3.5
	for _, side in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 } }) do
		local sx, sz = side[1], side[2]
		local cx, cz = x + sx * (S / 2 - 0.6), z + sz * (S / 2 - 0.6)
		local size = if sx ~= 0 then Vector3.new(1, 1, S) else Vector3.new(S, 1, 1)
		K.Deco(
			m,
			{ Name = "Rail", Size = size, CFrame = CFrame.new(cx, top + railH, cz), Color = WHITE, CanCollide = true }
		)
		for k = -2, 2 do
			local px = if sx ~= 0 then cx else x + k * (S / 4.4)
			local pz = if sx ~= 0 then z + k * (S / 4.4) else cz
			K.Deco(
				m,
				{
					Name = "Post",
					Size = Vector3.new(1, railH, 1),
					CFrame = CFrame.new(px, top + railH / 2, pz),
					Color = WHITE,
					CanCollide = true,
				}
			)
		end
	end
	-- diving board out over the hub (-Z) with neon chevrons pointing off the end
	local L: number = t.Board
	local boardZ = z - S / 2 - L / 2
	-- > 40, board 7 x 18 -> 12 x 26
	K.Part(
		m,
		{ Name = "Board", Size = Vector3.new(12, 1.4, L), CFrame = CFrame.new(x, top - 0.7, boardZ), Color = WHITE }
	)
	K.Part(
		m,
		{
			Name = "BoardStrut",
			Size = Vector3.new(3, 6, 3),
			CFrame = CFrame.new(x, top - 4.4, z - S / 2 - 3),
			Color = rock[2] or rock[1],
		}
	)
	K.Deco(
		m,
		{
			Name = "BoardTip",
			Size = Vector3.new(12.4, 0.6, 1.2),
			CFrame = CFrame.new(x, top + 0.2, z - S / 2 - L + 0.6),
			Color = accent,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	for k = 1, 3 do
		local cz = z - S / 2 - k * (L / 4)
		for s = -1, 1, 2 do
			local cf = CFrame.new(x + s * 2.2, top + 0.12, cz) * CFrame.Angles(0, math.rad(s * 35), 0)
			K.Deco(
				m,
				{
					Name = "Arrow",
					Size = Vector3.new(0.7, 0.2, 3.2),
					CFrame = cf,
					Color = accent,
					Material = Enum.Material.Neon,
					CastShadow = false,
				}
			)
		end
	end
	-- the sign, left of the board, facing the player who arrives on the deck (+Z side)
	local signAt = Vector3.new(x - S / 2 + 6, top, z - S / 2 + 2.5)
	K.Sign(
		m,
		CFrame.lookAt(signAt, signAt + Vector3.new(0, 0, 1)),
		"✈️ JUMP OFF + SPACE = GLIDE!",
		{ Width = 16, Height = 4.5, Color = accent, Frame = WHITE, TextColor = WHITE }
	)
	m.Parent = parent
	return m
end

function HubTowers.Build(): number
	local root = Workspace:FindFirstChild("FlightCourses")
	if not root then
		warn("[HubTowers] Workspace.FlightCourses not found")
		return 0
	end
	local built = 0
	for worldId, world in pairs(F.Worlds) do
		local hub = root:FindFirstChild(worldId)
		if not (hub and world.Tower) then
			continue
		end
		local old = hub:FindFirstChild("ArrivalTower")
		if old then
			old:Destroy()
		end
		local m = buildTower(hub, world)
		local parts = 0
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		print(`[HubTowers] {worldId}: arrival tower ({parts} parts), deck top y {world.Tower.Top}`)
		built += 1
	end
	return built
end

return HubTowers
