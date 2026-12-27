--!strict
-- Short messages about weapons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = SkyTree:WaitForChild("Remotes")
local weaponsRemote = remotes:WaitForChild("Weapons", 60) :: RemoteEvent

local WeaponView = require(script.Parent.WeaponView)
local WeaponShop = require(script.Parent.WeaponShop)

local WeaponMessage = {}

-- a note over the bottom (bought / not enough coins)
local toast = UIKit.label(
	WeaponView.gui,
	"",
	UDim2.fromOffset(420, 34),
	UDim2.new(0.5, -210, 1, -190),
	24,
	5,
	WeaponView.rgb(255, 235, 120),
	3
)
toast.Visible = false
local toastId = 0
function WeaponMessage.say(text: string)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(2.4, function()
		if toastId == id then
			toast.Visible = false
		end
	end)
end
weaponsRemote.OnClientEvent:Connect(function(kind: string, key: any, price: any)
	local w = typeof(key) == "string" and WeaponView.W[key]
	if not w then
		return
	end
	if kind == "Bought" then
		WeaponMessage.say(
			"✨ "
				.. w.Icon
				.. " "
				.. w.Display
				.. (WeaponShop.UNIFIED and " is yours! It's in your hotbar" or " is yours! Press 4")
		)
	elseif kind == "Selected" then
		if not WeaponShop.UNIFIED then
			WeaponMessage.say(w.Icon .. " " .. w.Display .. " is in slot 4")
		end
		WeaponShop.refreshCards()
	elseif kind == "Broke" then
		WeaponMessage.say(
			"💰 You need " .. (Config.Abbrev and Config.Abbrev(price or 0) or tostring(price)) .. " coins"
		)
	end
end)

return WeaponMessage
