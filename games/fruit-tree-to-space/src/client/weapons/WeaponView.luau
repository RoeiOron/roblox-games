--!strict
-- What the weapon files share.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local WeaponView = {}

WeaponView.W = Config.Weapons
WeaponView.RC = Config.Ragdoll
WeaponView.rgb = Color3.fromRGB
WeaponView.INK = UIKit.INK or WeaponView.rgb(15, 15, 22)

WeaponView.gui = Instance.new("ScreenGui")
WeaponView.gui.Name = "SkyTreeWeapons"
WeaponView.gui.ResetOnSpawn = false
WeaponView.gui.DisplayOrder = 12
WeaponView.gui.Parent = player:WaitForChild("PlayerGui")

function WeaponView.charParts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return char, hum, root
end

function WeaponView.fitScale(obj: GuiObject, w: number, h: number)
	local sc = Instance.new("UIScale")
	sc.Parent = obj
	local function upd()
		local vp = camera.ViewportSize
		sc.Scale = math.clamp(math.min((vp.X - 24) / w, (vp.Y - 90) / h), 0.45, 1)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(upd)
	upd()
end

return WeaponView
