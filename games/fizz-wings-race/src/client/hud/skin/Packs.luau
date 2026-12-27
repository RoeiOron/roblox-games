--!strict
-- The Fizz packs at the bottom, and the settings button.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ShopSkin = require(script.Parent.Parent.Parent.shop.ShopSkin)

local SkinBasics = require(script.Parent.SkinBasics)
local OfferButton = require(script.Parent.OfferButton)

local Packs = {}

-- Bottom Fizz-pack buttons (+114B Fizz...): the corner price "R$29" becomes [green coin] 29 with no
-- plate. HudController keeps writing the original label (hidden here); we mirror it into a tag.
function Packs.skinPacks(root: Instance)
	local bottom = root:WaitForChild("Bottom")
	local row = bottom:WaitForChild("Frame")
	for index, name in ipairs({ "PackS", "PackM", "PackL" }) do
		local button = row:FindFirstChild(name)
		if button and button:IsA("GuiObject") then
			button.ZIndex = 4 - index -- The left button draws above its right neighbour, so its Robux icon + price (they stick out to the right) are not hidden behind it
		end
		local original = if button then button:FindFirstChild("Price") else nil
		if button and original and original:IsA("TextLabel") then
			original.TextTransparency = 1
			local stroke = original:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Enabled = false
			end
			local tag = Instance.new("Frame")
			tag.Name = "PriceTag"
			tag.BackgroundTransparency = 1
			tag.AnchorPoint = Vector2.new(1, 0.5)
			tag.Position = UDim2.new(1, 5, 0, 3)
			tag.Size = UDim2.fromOffset(60, 20)
			tag.ZIndex = 3
			tag:SetAttribute("Color", Color3.new(1, 1, 1))
			local list = Instance.new("UIListLayout")
			list.FillDirection = Enum.FillDirection.Horizontal
			list.HorizontalAlignment = Enum.HorizontalAlignment.Right
			list.VerticalAlignment = Enum.VerticalAlignment.Center
			list.Padding = UDim.new(0, 2)
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Parent = tag
			tag.Parent = button
			local label: TextLabel = original
			local function render()
				OfferButton.renderPrice(tag, label.Text, 20, 2.5)
			end
			label:GetPropertyChangedSignal("Text"):Connect(render)
			render()
		end
	end
end

function Packs.skinSettings(root: Instance)
	local button = root:FindFirstChild("SettingsButton")
	if not (button and button:IsA("GuiButton")) then
		return
	end
	local T = SkinBasics.S.Topbar
	local gui = Instance.new("ScreenGui")
	gui.Name = "HudTopbar"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	button.Parent = gui
	button.AnchorPoint = Vector2.new(0, 0.5)
	button.Size = UDim2.fromOffset(T.Size, T.Size)
	local g = button:FindFirstChildOfClass("UIGradient")
	if g then
		g.Enabled = false
	end
	button.BackgroundColor3 = T.Color
	button.BackgroundTransparency = T.Alpha
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(1, 0)
	end
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Enabled = false
	end
	local label = button:FindFirstChild("Label")
	if label and label:IsA("GuiObject") then
		label.Visible = false
	end
	local art = ShopSkin.art(button, SkinBasics.UI, T.Art, "⚙️", 30)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.72, 0.72)
	local function place()
		local inset = GuiService.TopbarInset
		button.Position = UDim2.fromOffset(inset.Min.X + T.Gap, inset.Min.Y + inset.Height / 2)
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	place()
end

return Packs
