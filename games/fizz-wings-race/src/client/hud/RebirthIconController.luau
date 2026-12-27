--!strict
-- The HUD shows the rebirth icon as an emoji (the recycle arrows) inside text: the Rebirth button, the
-- rebirth counter, AUTO REBIRTH, the Gear rows, toasts. This controller swaps that emoji for the
-- picture ShopUiConfig.Images.Rebirth: it cuts the emoji out of the label's text and puts an
-- ImageLabel in its place (left of the text, or centred when the label held nothing else). The window
-- header icon and the shop card use the same picture through ShopSkin.art (ArtDef.Image).
-- Images.Rebirth empty = nothing happens (the old icons stay). Visuals only; one Text listener per
-- label under MainHUD.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local RebirthIconController = { Priority = 110 }

local SIZE = 0.9 -- picture height as a share of the label height
local GAP = 4 -- px between the picture and the text
local EMOJIS = { "\u{267B}\u{FE0F}", "\u{267B}" }

type Slot = { image: ImageLabel, pad: UIPadding, mine: string? } -- mine = the text this controller wrote last: its own change is ignored when the (deferred) Text signal fires
local slots: { [Instance]: Slot } = {}

local function strip(text: string): (string, boolean)
	local found = false
	for _, emoji in ipairs(EMOJIS) do
		local replaced, count = string.gsub(text, emoji, "")
		if count > 0 then
			text, found = replaced, true
		end
	end
	if found then
		text = (string.gsub(text, "^%s+", ""))
	end
	return text, found
end

local function layout(label: TextLabel | TextButton, slot: Slot)
	local only = label.Text == ""
	local padding = if only then 0 else math.floor(label.AbsoluteSize.Y * SIZE + GAP)
	slot.pad.PaddingLeft = UDim.new(0, padding)
	slot.image.AnchorPoint = if only then Vector2.new(0.5, 0.5) else Vector2.new(0, 0.5)
	-- children sit inside the padding, so a left-aligned picture moves back by the padding
	slot.image.Position = if only then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, -padding, 0.5, 0)
end

local function makeSlot(label: TextLabel | TextButton, icon: string): Slot
	for _, name in ipairs({ "RebirthIcon", "RebirthIconPad" }) do -- a clone of an already dressed label brings its own copies: start clean
		local old = label:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local pad = Instance.new("UIPadding")
	pad.Name = "RebirthIconPad"
	pad.Parent = label
	local image = Instance.new("ImageLabel")
	image.Name = "RebirthIcon"
	image.BackgroundTransparency = 1
	image.Image = icon
	image.ScaleType = Enum.ScaleType.Fit
	image.Size = UDim2.fromScale(SIZE, SIZE)
	image.ZIndex = label.ZIndex + 1
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = image
	image.Parent = label
	local slot: Slot = { image = image, pad = pad, mine = nil }
	slots[label] = slot
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if image.Visible then
			layout(label, slot)
		end
	end)
	return slot
end

local function onText(label: TextLabel | TextButton, icon: string)
	local slot = slots[label]
	if slot and slot.mine ~= nil and label.Text == slot.mine then
		return -- the change we made ourselves (the emoji cut out)
	end
	local text, found = strip(label.Text)
	if found then
		local own = slot or makeSlot(label, icon)
		own.mine = text
		label.Text = text
		own.image.Visible = true
		layout(label, own)
	elseif slot then
		slot.mine = nil
		slot.image.Visible = false -- the label changed to text without the emoji (a Gear row going back to its price)
		slot.pad.PaddingLeft = UDim.new(0, 0)
	end
end

local function watch(instance: Instance, icon: string)
	if instance:IsA("TextLabel") or instance:IsA("TextButton") then
		local label = instance :: TextLabel | TextButton
		label:GetPropertyChangedSignal("Text"):Connect(function()
			onText(label, icon)
		end)
		onText(label, icon)
	end
end

function RebirthIconController:Init() end

function RebirthIconController:Start()
	local icon: string = ShopUiConfig.Images.Rebirth
	if icon == "" then
		return -- no picture uploaded yet
	end
	local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	for _, descendant in ipairs(hud:GetDescendants()) do
		watch(descendant, icon)
	end
	hud.DescendantAdded:Connect(function(descendant)
		task.defer(watch, descendant, icon)
	end)
end

return RebirthIconController
