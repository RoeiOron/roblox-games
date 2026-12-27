--!strict
-- A pancake "kind" is a short text: stage number plus an optional code, like "1", "3G" or "1L1".
-- Being this small, a whole stack fits in one attribute and one save field.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PancakeSettings = require(Shared.settings.Pancakes)

local PancakeKinds = {}

function PancakeKinds.parse(kind: string): (number, string?)
	local tier = tonumber(kind:sub(1, 1)) or 1
	local code = kind:sub(2)
	return tier, if code ~= "" then code else nil
end

function PancakeKinds.mutation(code: string?): MutationDef?
	if not code or code == "" then
		return nil
	end
	for _, m in ipairs(PancakeSettings.Mutations) do
		if m.code == code then
			return m :: MutationDef
		end
	end
	for _, m in ipairs(PancakeSettings.Legendaries) do
		if m.code == code then
			return m :: MutationDef
		end
	end
	return nil
end

function PancakeKinds.isLegendary(kind: string): boolean
	return kind:sub(2, 2) == "L"
end

function PancakeKinds.value(kind: string): number
	local tier, code = PancakeKinds.parse(kind)
	local m = PancakeKinds.mutation(code)
	if m and m.value then
		return m.value
	end
	return (PancakeSettings.Tiers[tier] or PancakeSettings.Tiers[1]).value * (if m then m.mult else 1)
end

function PancakeKinds.name(kind: string): string
	local tier, code = PancakeKinds.parse(kind)
	local m = PancakeKinds.mutation(code)
	if m and m.value then
		return m.name
	end
	local base = (PancakeSettings.Tiers[tier] or PancakeSettings.Tiers[1]).name
	return if m then m.name .. " " .. base else base
end

function PancakeKinds.decal(kind: string): number?
	local _, code = PancakeKinds.parse(kind)
	local m = PancakeKinds.mutation(code)
	return if m then m.decal else nil
end

function PancakeKinds.style(kind: string): (Color3, Enum.Material, number)
	local tier, code = PancakeKinds.parse(kind)
	local m = PancakeKinds.mutation(code)
	local t = PancakeSettings.Tiers[tier] or PancakeSettings.Tiers[1]
	if m then
		return m.color, m.material, m.scale or 1
	end
	return t.color, Enum.Material.SmoothPlastic, 1
end

-- Slightly different shades, so pancakes of one kind don't melt into a single block.
function PancakeKinds.tone(color: Color3, index: number): Color3
	local k = if index % 2 == 0 then 0.9 else 1.0
	k += ((index * 7) % 5) * 0.012
	return Color3.new(math.clamp(color.R * k, 0, 1), math.clamp(color.G * k, 0, 1), math.clamp(color.B * k, 0, 1))
end

-- Every kind in the game, in the order the index shows them.
function PancakeKinds.all(): { string }
	local out = {}
	for i = 1, #PancakeSettings.Tiers do
		table.insert(out, tostring(i))
		for _, m in ipairs(PancakeSettings.Mutations) do
			table.insert(out, tostring(i) .. m.code)
		end
	end
	for _, l in ipairs(PancakeSettings.Legendaries) do
		table.insert(out, "1" .. l.code)
	end
	return out
end

return PancakeKinds
