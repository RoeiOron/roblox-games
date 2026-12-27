--!strict
-- One name for the small 3D pictures in the shop. The parts are in art/.

local Parts = require(script.Parent.art.Parts)
local Mount = require(script.Parent.art.Mount)
require(script.Parent.art.Items)
require(script.Parent.art.Drinks)
require(script.Parent.art.Wings)

local ShopArt = {}

ShopArt.Kinds = Parts.Kinds
ShopArt.mount = Mount.mount

return ShopArt
