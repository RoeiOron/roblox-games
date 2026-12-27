--!strict
-- Prices on displays in the world, kept in step with the shop.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Store = require(script.Parent.Parent.state.Store)
type Display = { key: string, label: TextLabel?, original: string, last: number }

local ShopState = require(script.Parent.ShopState)

local PriceLabels = {}

-- Fountain / Titan displays
local function priceLabelOf(model: Instance, passKey: string): TextLabel?
	local wanted = string.format(Config.MapLabels.Price, Format.Comma(Config.Passes[passKey].Price))
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == wanted then
			return d
		end
	end
	return nil
end

function PriceLabels.refreshDisplays()
	for _, display in pairs(ShopState.displays) do
		if display.label then
			display.label.Text = if Store.Owns(display.key) then ShopState.S.Owned else display.original
		end
	end
end

local function bindDisplay(instance: Instance, passKey: any)
	if
		not instance:IsA("BasePart")
		or ShopState.displays[instance]
		or type(passKey) ~= "string"
		or not Config.Passes[passKey]
	then
		return
	end
	local model = instance.Parent
	local label = if model then priceLabelOf(model, passKey) else nil
	local display: Display = { key = passKey, label = label, original = if label then label.Text else "", last = 0 }
	ShopState.displays[instance] = display
	instance.Touched:Connect(function(hit: BasePart)
		local character = ShopState.localPlayer.Character
		if not character or not hit:IsDescendantOf(character) then
			return
		end
		local now = os.clock()
		if now - display.last < ShopState.M.TouchPromptCooldown then
			return
		end
		display.last = now
		if not Store.Owns(passKey) then
			if passKey == "TitanBundle" then -- the Titan podium opens its own card first
				require(script.Parent.TitanPopupController).Open()
			else
				Store.PromptPass(passKey)
			end
		end
	end)
	instance.Destroying:Connect(function()
		ShopState.displays[instance :: BasePart] = nil
	end)
	PriceLabels.refreshDisplays()
end

function PriceLabels.watchDisplays()
	for _, instance in ipairs(CollectionService:GetTagged(ShopState.TAGS.FountainDisplay)) do
		bindDisplay(instance, instance:GetAttribute("PassName"))
	end
	CollectionService:GetInstanceAddedSignal(ShopState.TAGS.FountainDisplay):Connect(function(instance)
		bindDisplay(instance, instance:GetAttribute("PassName"))
	end)
	for _, instance in ipairs(CollectionService:GetTagged(ShopState.TAGS.TitanStatue)) do
		bindDisplay(instance, "TitanBundle")
	end
	CollectionService:GetInstanceAddedSignal(ShopState.TAGS.TitanStatue):Connect(function(instance)
		bindDisplay(instance, "TitanBundle")
	end)
end

return PriceLabels
