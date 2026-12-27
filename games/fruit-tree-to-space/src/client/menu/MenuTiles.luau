--!strict
-- One tile per window, each with a small 3D icon.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local MenuButton = require(script.Parent.MenuButton)

local MenuTiles = {}

-- MENU ICONS: cartoon 3D models in
-- ReplicatedStorage.SkyTree.MenuIconModels, shown in a ViewportFrame on each tile.
-- A still picture: rendered once, no per-frame cost. The name is a normal label in the
-- game font (the old uploaded Gifts/Shop pictures in Config.MenuIcons had the name painted
-- in another font + a black border, so they're not used any more).
local iconModels = ReplicatedStorage.SkyTree:FindFirstChild("MenuIconModels")
local ICON_YAW = { Gifts = 25, Shop = -25, Items = 20, Pets = 0 } -- turn a bit = 3/4 view (front = -Z)
local function viewportIcon(parent: GuiObject, key: string, z: number): ViewportFrame?
	local src = iconModels and iconModels:FindFirstChild(key)
	if not src then
		return nil
	end
	local vf = Instance.new("ViewportFrame")
	vf.Name = "Icon3D"
	vf.BackgroundTransparency = 1
	vf.AnchorPoint = Vector2.new(0.5, 0)
	vf.Position = UDim2.new(0.5, 0, 0, 1)
	vf.Size = UDim2.fromOffset(62, 52)
	vf.ZIndex = z
	vf.Ambient = Color3.fromRGB(205, 205, 215)
	vf.LightColor = Color3.fromRGB(255, 250, 240)
	vf.LightDirection = Vector3.new(-0.5, -1, 0.8)
	vf.Parent = parent
	local m = src:Clone()
	m:PivotTo(CFrame.Angles(0, math.rad(ICON_YAW[key] or 0), 0))
	m.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vf
	vf.CurrentCamera = cam
	-- fit the model: distance so its height (or width, for the 62x52 frame) fills ~85%
	local cf, size = m:GetBoundingBox()
	local s = math.max(size.Y, size.X / (62 / 52), size.Z * 0.6)
	local d = (s / 2) / math.tan(math.rad(15)) * 1.18
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, s * 0.12, -d), cf.Position)
	return vf
end

MenuTiles.badges = {} :: { [string]: Frame }
local function menuTile(
	order: number,
	key: string,
	icon: string,
	text: string,
	color: Color3,
	soon: boolean?
): TextButton
	local b = MenuParts.chunkyButton(MenuButton.strip, color, UDim2.fromOffset(MenuButton.TILE, MenuButton.TILE))
	b.Name = key .. "Button"
	b.LayoutOrder = order
	b:FindFirstChildOfClass("UIStroke"):Destroy() -- no black outline
	MenuParts.studs(b, MenuButton.TILE, MenuButton.TILE, 4) -- LEGO studs on the tile color
	if not viewportIcon(b, key, 5) then -- no 3D model for it: the emoji
		MenuParts.label(b, icon, UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 4), 44, nil, 0).ZIndex = 5
	end
	-- the name in the game font (Nunito + ink outline), like every other button
	MenuParts.label(b, text, UDim2.new(1, 8, 0, 24), UDim2.new(0, -4, 1, -25), 22, Color3.new(1, 1, 1), 3).ZIndex = 8
	MenuButton.tileArt(b, key) -- the picture tile replaces all of the above once it has loaded
	MenuTiles.badges[key] = MenuButton.redBadge(b)
	if soon then
		local tag = MenuParts.label(
			b,
			"SOON",
			UDim2.fromOffset(42, 15),
			UDim2.new(1, -42, 0, 2),
			15,
			Color3.fromRGB(255, 240, 120),
			2.5
		)
		tag.Rotation = 10
		tag.ZIndex = 9
	end
	b.Activated:Connect(function()
		MenuButton.setStrip(false)
		openWindow:Fire(soon and "Soon" or key, key)
	end)
	return b
end
menuTile(1, "Shop", "🛒", "Shop", Color3.fromRGB(40, 150, 255))
menuTile(2, "Items", "🎒", "Items", Color3.fromRGB(70, 200, 70))
-- Pets: manage your helpers from anywhere (PetsAndEggs opens on "My Helpers").
-- Hatching stays at the Egg stall on your plot.
menuTile(3, "Pets", "🐾", "Pets", Color3.fromRGB(240, 90, 160))
-- Settings: height units (m | ft), music and sound effects
menuTile(4, "Settings", "⚙️", "Settings", Color3.fromRGB(150, 95, 230)) -- purple, like its picture tile

return MenuTiles
