--!strict
--[[
	makes a pet's 3D model, the same way
	for the world (Helpers) and the 3D cards (PetsAndEggs).

	  PetModels.Get(key) -> Model?   a fresh copy of its template in HelperModels (nil = no model yet)

	GOLDEN pets (Config.Helpers[key].Golden, keys "Gold_<Key>") use their Base pet's template
	covered in GOLD: every mesh gets a solid gold copy just inside it, and the normal textured
	mesh turns half see-through on top, so the face and details still show. It works in
	ViewportFrames too (Highlights don't).

	Template convention (tools/BuildHelperModels): Root at the feet (PrimaryPart),
	front = -Z, Body + WingL / WingR (flyers, with a "Hinge" attribute). The gold copies keep the
	same names + Hinge, so gold wings flap with the normal ones.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Parent.settings)

local PetModels = {}

local templates = ReplicatedStorage.SkyTree:WaitForChild("HelperModels", 10)

PetModels.GOLD = Color3.fromRGB(255, 196, 46)
PetModels.SKIN_SEE_THROUGH = 0.62 -- how see-through the normal skin is over the gold (more = more gold)

-- the template a pet uses (golden pets: their normal pet's)
function PetModels.TemplateKey(key: string): string
	local h = Config.Helpers[key]
	return (h and h.Base) or key
end

-- cover a model in gold (see the top)
function PetModels.Goldify(m: Model)
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") and p.Name ~= "Root" and not p:GetAttribute("GoldCore") then
			local core = p:Clone()
			for _, c in core:GetChildren() do
				c:Destroy()
			end
			pcall(function()
				core.TextureID = ""
			end)
			core.Color = PetModels.GOLD
			core.Material = Enum.Material.SmoothPlastic
			core.Reflectance = 0.08
			core.Transparency = 0
			core.Size = p.Size * 0.985
			core.CFrame = p.CFrame
			core:SetAttribute("GoldCore", true)
			core.Parent = p.Parent
			p.Transparency = PetModels.SKIN_SEE_THROUGH
			p.CastShadow = false
		end
	end
	m:SetAttribute("Golden", true)
end

function PetModels.Get(key: string): Model?
	local t = templates and templates:FindFirstChild(PetModels.TemplateKey(key))
	if not t then
		return nil
	end
	local m = t:Clone()
	m.Name = key
	local h = Config.Helpers[key]
	if h and h.Golden then
		PetModels.Goldify(m)
	end
	return m
end

return PetModels
