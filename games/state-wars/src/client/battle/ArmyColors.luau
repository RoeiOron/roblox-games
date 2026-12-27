--!strict
-- Who gets which colour and emblem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Theme = require(script.Parent.Parent.ui.Theme)
local MyProfile = require(script.Parent.Parent.menu.MyProfile)

local ArmyColors = {}

function ArmyColors.assignColors(data: any): { [number]: Color3 }
	local colors = {}
	local mine = MyProfile.colorById(data.slots[data.you].color or MyProfile.profile.Color)
	local myTeam = data.slots[data.you].team
	local others = {}
	for _, c in Config.Colors do
		if c.c ~= mine then
			others[#others + 1] = c.c
		end
	end
	local enemyBase = others[1]
	for _, c in Config.Colors do
		if c.id == "Red" and c.c ~= mine then
			enemyBase = c.c
		end
	end
	-- 3v3: always BLUE (your team) vs RED (enemy team), whatever colour you picked; teammates are only a
	-- slightly lighter/darker blue so a team never reads as two colours
	if data.teams then
		mine = Color3.fromRGB(64, 140, 235)
		enemyBase = Color3.fromRGB(230, 70, 62)
	end
	local oi, ai, ei = 1, 0, 0
	for s, info in data.slots do
		if s == data.you then
			colors[s] = mine
		elseif data.teams then
			if info.team == myTeam then
				ai += 1
				colors[s] = mine:Lerp(if ai % 2 == 0 then Theme.BLACK else Theme.WHITE, 0.16)
			else
				ei += 1
				colors[s] =
					enemyBase:Lerp(if ei == 2 then Theme.WHITE elseif ei == 3 then Theme.BLACK else enemyBase, 0.16)
			end
		else
			colors[s] = others[(oi - 1) % #others + 1]:Lerp(Theme.BLACK, 0.12 * ((oi - 1) // #others))
			oi += 1
		end
	end
	return colors
end

-- team games: your team gets star/diamond/heart (you always the star), the enemy spade/club/triangle
function ArmyColors.assignEmblems(data: any): { [number]: string }?
	if not data.teams then
		return nil
	end
	local out = {}
	local myTeam = data.slots[data.you].team
	local mineIcons, theirIcons = { "★", "♦", "♥", "●" }, { "♠", "♣", "▲", "■" }
	out[data.you] = mineIcons[1]
	local a, e = 1, 0
	for s, info in data.slots do
		if s ~= data.you then
			if info.team == myTeam then
				a += 1
				out[s] = mineIcons[(a - 1) % #mineIcons + 1]
			else
				e += 1
				out[s] = theirIcons[(e - 1) % #theirIcons + 1]
			end
		end
	end
	return out
end

return ArmyColors
