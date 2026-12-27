--!strict
-- Styles for a plot.

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local BaseStyles = {}

-- Base styles (change how your plot looks). Coins or a Robux gamepass.
-- Roles = the StyleRole attribute on the plot's parts in Workspace.World.Plots.
local M = Enum.Material
BaseStyles.BaseStyles = {
	{
		Name = "Meadow",
		Price = 0,
		Colors = {
			TileA = rgb(132, 200, 80),
			TileB = rgb(116, 184, 70),
			Border = rgb(150, 150, 160),
			BorderTop = rgb(175, 175, 185),
			Hedge = rgb(46, 125, 60),
			Path = rgb(214, 190, 150),
			Trim = rgb(110, 70, 42),
			Lamp = rgb(255, 225, 140),
		},
	},
	{
		Name = "Desert",
		Price = 15000,
		Colors = {
			TileA = rgb(236, 204, 140),
			TileB = rgb(222, 186, 120),
			Border = rgb(196, 140, 90),
			BorderTop = rgb(214, 165, 110),
			Hedge = rgb(80, 150, 70),
			Path = rgb(190, 110, 70),
			Trim = rgb(150, 90, 50),
			Lamp = rgb(255, 180, 90),
		},
		Materials = { TileA = M.Sand, TileB = M.Sand },
	},
	{
		Name = "Snow",
		Price = 5e6,
		Colors = {
			TileA = rgb(240, 246, 255),
			TileB = rgb(220, 232, 248),
			Border = rgb(150, 190, 230),
			BorderTop = rgb(200, 225, 250),
			Hedge = rgb(40, 95, 70),
			Path = rgb(190, 200, 215),
			Trim = rgb(90, 110, 140),
			Lamp = rgb(170, 220, 255),
		},
		Materials = { TileA = M.Snow, TileB = M.Snow, BorderTop = M.Ice },
	},
	{
		Name = "Zen Stone",
		Price = 2.5e9,
		Colors = {
			TileA = rgb(160, 160, 165),
			TileB = rgb(140, 140, 148),
			Border = rgb(70, 70, 78),
			BorderTop = rgb(95, 95, 105),
			Hedge = rgb(90, 160, 80),
			Path = rgb(235, 235, 225),
			Trim = rgb(150, 40, 40),
			Lamp = rgb(255, 120, 90),
		},
		Materials = { TileA = M.Slate, TileB = M.Slate, Border = M.Cobblestone },
	},
	{
		Name = "Autumn",
		Price = 7.5e11,
		Colors = {
			TileA = rgb(214, 140, 60),
			TileB = rgb(196, 110, 50),
			Border = rgb(120, 80, 50),
			BorderTop = rgb(150, 100, 60),
			Hedge = rgb(200, 70, 40),
			Path = rgb(170, 130, 90),
			Trim = rgb(90, 55, 35),
			Lamp = rgb(255, 190, 80),
		},
		Materials = { TileA = M.Grass, TileB = M.Grass },
	},
	{
		Name = "Candy",
		GamePassId = 2005724428,
		RobuxPrice = 79,
		Colors = {
			TileA = rgb(255, 190, 220),
			TileB = rgb(255, 250, 252),
			Border = rgb(130, 220, 200),
			BorderTop = rgb(180, 240, 225),
			Hedge = rgb(255, 120, 190),
			Path = rgb(240, 80, 90),
			Trim = rgb(255, 255, 255),
			Lamp = rgb(255, 150, 230),
		},
	},
	{
		Name = "Lava",
		GamePassId = 2004998420,
		RobuxPrice = 99,
		Colors = {
			TileA = rgb(45, 40, 40),
			TileB = rgb(70, 38, 32),
			Border = rgb(30, 25, 25),
			BorderTop = rgb(255, 110, 30),
			Hedge = rgb(60, 30, 25),
			Path = rgb(255, 90, 30),
			Trim = rgb(40, 35, 35),
			Lamp = rgb(255, 100, 30),
		},
		Materials = { TileA = M.Basalt, TileB = M.CrackedLava, BorderTop = M.Neon, Path = M.Neon },
	},
	{
		Name = "Galaxy",
		GamePassId = 2004524456,
		RobuxPrice = 149,
		Colors = {
			TileA = rgb(35, 25, 70),
			TileB = rgb(55, 35, 105),
			Border = rgb(20, 15, 40),
			BorderTop = rgb(140, 90, 255),
			Hedge = rgb(90, 60, 170),
			Path = rgb(120, 200, 255),
			Trim = rgb(30, 25, 50),
			Lamp = rgb(170, 120, 255),
		},
		Materials = { BorderTop = M.Neon, Path = M.Neon, Hedge = M.Glass },
	},
}

return BaseStyles
