--!strict
-- Removes the two dark "eye" spots on the Titan statue's helmet. The statue's baked texture is
-- loaded into an EditableImage, the cleaned texels from Shared/TitanTexturePatch are written over
-- it, and the result is shown on the mesh (TextureContent). If anything fails (EditableImage not
-- allowed, asset not loadable) the original texture simply stays - never an error.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Patch = require(ReplicatedStorage.Shared.visuals.TitanTexturePatch)

local TitanTextureController = {}
TitanTextureController.Priority = 250

local MESH_NAME = "body_geom"
local STATUE_NAME = "TitanStatue"

local image: EditableImage? = nil
local building = false
local done: { [Instance]: boolean } = {}

local function build(): EditableImage?
	if image then
		return image
	end
	local okImg, ei = pcall(function()
		return AssetService:CreateEditableImageAsync(Content.fromAssetId(Patch.AssetId))
	end)
	if not okImg or ei == nil then
		return nil
	end
	local img = ei :: EditableImage
	if img.Size.X ~= Patch.Width or img.Size.Y ~= Patch.Height then
		img:Destroy()
		return nil
	end
	local size = img.Size
	local okPatch = pcall(function()
		local buf = img:ReadPixelsBuffer(Vector2.zero, size)
		for _, run in ipairs(Patch.Runs) do
			local ys, xs, hex = string.match(run, "^(%d+) (%d+) (%x+)$")
			if ys and xs and hex then
				local offset = (tonumber(ys) :: number * Patch.Width + (tonumber(xs) :: number)) * 4
				for i = 0, #hex // 6 - 1 do
					local o = offset + i * 4
					buffer.writeu8(buf, o, tonumber(string.sub(hex, i * 6 + 1, i * 6 + 2), 16) :: number)
					buffer.writeu8(buf, o + 1, tonumber(string.sub(hex, i * 6 + 3, i * 6 + 4), 16) :: number)
					buffer.writeu8(buf, o + 2, tonumber(string.sub(hex, i * 6 + 5, i * 6 + 6), 16) :: number)
				end
			end
		end
		img:WritePixelsBuffer(Vector2.zero, size, buf)
	end)
	if not okPatch then
		img:Destroy()
		return nil
	end
	image = img
	return img
end

local function apply(mesh: Instance)
	if done[mesh] or not mesh:IsA("MeshPart") then
		return
	end
	if mesh.Name ~= MESH_NAME or mesh:FindFirstAncestor(STATUE_NAME) == nil then
		return
	end
	done[mesh] = true
	task.spawn(function()
		while building do
			task.wait()
		end
		building = true
		local img = build()
		building = false
		if img and mesh.Parent then
			mesh.TextureContent = Content.fromObject(img)
		end
	end)
end

function TitanTextureController:Start()
	local map = Workspace:FindFirstChild("Map")
	local statue = map and map:FindFirstChild(STATUE_NAME)
	if statue then
		for _, d in ipairs(statue:GetDescendants()) do
			apply(d)
		end
	end
	Workspace.DescendantAdded:Connect(apply)
end

return TitanTextureController
