--!strict
-- One name for the brick-style building kit. The parts are in lego/.

local Bricks = require(script.Parent.lego.Bricks)
local Nature = require(script.Parent.lego.Nature)
local Gates = require(script.Parent.lego.Gates)
local Pads = require(script.Parent.lego.Pads)
local Brickify = require(script.Parent.lego.Brickify)

local Walls = require(script.Parent.lego.Walls)
export type WallOpts = Walls.WallOpts

local LegoKit = {}

LegoKit.Material = Bricks.Material
LegoKit.VariantName = Bricks.VariantName
LegoKit.Font = Bricks.Font
LegoKit.Palette = Bricks.Palette
LegoKit.Tops = Bricks.Tops
LegoKit.Sizes = Bricks.Sizes
LegoKit.Stud = Bricks.Stud
LegoKit.Part = Bricks.Part
LegoKit.Deco = Bricks.Deco
LegoKit.Shade = Bricks.Shade
LegoKit.RoundBox = Bricks.RoundBox
LegoKit.Floor = Bricks.Floor
LegoKit.Wall = Walls.Wall
LegoKit.Tree = Nature.Tree
LegoKit.Rock = Nature.Rock
LegoKit.Pillar = Gates.Pillar
LegoKit.Arch = Gates.Arch
LegoKit.Tunnel = Gates.Tunnel
LegoKit.Gate = Gates.Gate
LegoKit.Sign = Pads.Sign
LegoKit.Pad = Pads.Pad
LegoKit.Brickify = Brickify.Brickify

return LegoKit
