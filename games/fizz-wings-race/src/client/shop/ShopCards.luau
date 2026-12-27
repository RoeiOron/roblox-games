--!strict
-- The cards of the shop, section by section.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local ShopSkin = require(script.Parent.ShopSkin)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local ShopState = require(script.Parent.ShopState)
type Row = ShopState.Row

local ShopRows = require(script.Parent.ShopRows)

local ShopCards = {}

local function entryOf(isPass: boolean, key: string): any
	return if isPass then Config.Passes[key] else Config.Products[key]
end

-- Builds one card through `make` (which gets the purchase callback) and registers it for refresh.
local function addCard(
	isPass: boolean,
	key: string,
	compact: boolean,
	fixedSub: string?,
	make: (onBuyCallback: () -> ()) -> ShopSkin.Card
)
	local row: Row
	local card = make(function()
		ShopRows.onBuy(row)
	end)
	row = {
		key = key,
		isPass = isPass,
		frame = card.frame,
		sub = card.sub,
		button = card.button,
		label = card.label,
		skinned = true,
		compact = compact,
		fixedSub = fixedSub,
	}
	table.insert(ShopState.allRows, row)
end

-- Tile value placeholders: {fizz2x} / {wins2x} = minutes of that boost in Product.Boosts, {pack} = bar fill of Product.FizzPack.
local function tileValue(template: string, entry: any): string
	return (
		string.gsub(template, "{(%w+)}", function(key: string): string
			local seconds = if entry.Boosts then entry.Boosts[key] else nil
			if seconds then
				return string.format("%dM", math.floor(seconds / 60))
			end
			if key == "pack" and entry.FizzPack then
				local pack = Config.Products[entry.FizzPack]
				return string.format("%d%%", math.floor(((pack and pack.CapFraction) or 1) * 100 + 0.5))
			end
			return ""
		end)
	)
end

local function bundleTiles(def: any, entry: any): { ShopSkin.Tile }
	local tiles: { ShopSkin.Tile } = {}
	if def.Tiles then
		for _, t in ipairs(def.Tiles) do
			table.insert(tiles, {
				Label = t.Label,
				Art = ShopState.S.Icons[t.Icon] or "",
				ArtDef = ShopUiConfig.Art[t.Icon],
				Value = tileValue(t.Value, entry),
				Tier = t.Tier,
			})
		end
	elseif entry.Includes then
		for _, partKey in ipairs(entry.Includes) do
			local part = Config.Passes[partKey]
			if part then
				local text = ShopUiConfig.TileText[partKey]
				local value = if text then text[2] else nil
				if not value then
					local mult = part.FizzMult or part.WinsMult
					if mult then
						value = string.format("%sX", Format.Comma(mult))
					elseif part.FountainMult then
						value = "x" .. Format.Comma(part.FountainMult)
					else
						value = ""
					end
				end
				table.insert(tiles, {
					Label = if text then text[1] else string.upper(part.Name),
					Art = (if text and text[4] then text[4] else ShopState.S.Icons[partKey]) or "",
					ArtDef = ShopUiConfig.Art[partKey],
					Value = value,
					Tier = (if text then text[3] else nil) or ShopUiConfig.Tiers[partKey] or "Blue",
				})
			end
		end
	end
	return tiles
end

-- "47% OFF" only when the parts really cost more than the bundle (Titan Bundle: parts R$330 < price R$499, so no ribbon).
local function ribbonText(def: any, entry: any): string?
	local sum = 0
	if def.IsPass then
		for _, partKey in ipairs(entry.Includes or {}) do
			local part = Config.Passes[partKey]
			sum += if part then part.Price else 0
		end
	else
		for _, partKey in ipairs(entry.Parts or {}) do
			local part = Config.Products[partKey]
			sum += if part then part.Price else 0
		end
	end
	if sum <= 0 or entry.Price <= 0 then
		return nil
	end
	local percent = math.floor((1 - entry.Price / sum) * 100 + 0.5)
	if percent < ShopState.UI.RibbonMinPercent then
		return nil
	end
	return UiKit.Fill(ShopState.UI_TEXT.RibbonFormat, { pct = tostring(percent) })
end

function ShopCards.buildSkinned(root: Frame)
	local window = root:WaitForChild("Window_Shop") :: Frame
	local content = window:WaitForChild("Content") :: Frame
	window.Size = UDim2.fromOffset(ShopState.UI.Window.Width, ShopState.UI.Window.Height) -- bigger than the stored 560 x 480
	local limit = window:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		limit.MaxSize = Vector2.new(ShopState.UI.Window.Width, ShopState.UI.Window.Height)
	end
	ShopSkin.styleWindow(window, ShopState.UI)
	local list = ShopSkin.scroll(content, ShopState.UI)

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local sectionDefs: { [string]: any } = {}
	for _, def in ipairs(ShopUiConfig.Sections) do
		sectionDefs[def.Id] = def
	end
	local function header(id: string)
		local def = sectionDefs[id]
		ShopSkin.section(list, ShopState.UI, def.Emoji, def.Title, nextOrder())
	end

	-- keys that have a section of their own are not repeated under PASSES
	local placed: { [string]: boolean } = { ServerBoost = true }
	for key in pairs(ShopUiConfig.Hidden) do
		placed[key] = true
	end
	for _, def in ipairs(ShopUiConfig.Bundles) do
		placed[def.Key] = true
	end
	for _, keys in pairs(ShopUiConfig.BoostRows) do
		for _, key in ipairs(keys) do
			placed[key] = true
		end
	end

	-- Bundles (Titan Bundle, PRO PACK, the timed ULTRA PACK)
	header("Bundles")
	local bundles = ShopSkin.stack(list, ShopState.UI, nextOrder())
	for i, def in ipairs(ShopUiConfig.Bundles) do
		local entry = entryOf(def.IsPass, def.Key)
		if entry then
			local data: ShopSkin.BundleData = {
				Name = string.upper(entry.Name),
				Tag = def.Tag,
				Tier = def.Tier,
				Tiles = bundleTiles(def, entry),
				New = def.New,
				Ribbon = ribbonText(def, entry),
			}
			addCard(def.IsPass, def.Key, false, def.Sub, function(onBuyCallback)
				return ShopSkin.bundleRow(bundles, ShopState.UI, data, i, onBuyCallback)
			end)
		else
			warn(`[ShopController] ShopUiConfig.Bundles: unknown key {def.Key}`)
		end
	end

	-- Training Pads (the in-world stations, sold at their TrainingConfig prices): two per row, the x1000 pad full width
	header("Pads")
	local pads = ShopSkin.grid(list, ShopState.UI, nextOrder(), 2, ShopState.UI.Heights.Gym)
	local wideStack: Frame? = nil
	for i, key in ipairs(ShopUiConfig.Pads) do
		local product = Config.Products[key]
		if product then
			local wide = key == ShopUiConfig.WidePad
			local data: ShopSkin.GymData = {
				Name = UiKit.Fill(ShopState.UI_TEXT.PadName, { color = product.Color }),
				Mult = string.format(ShopState.UI_TEXT.PadMult, Format.Comma(product.Mult)),
				Icon = ShopUiConfig.PadIcon,
				Art = ShopUiConfig.Art[key],
				Tier = ShopUiConfig.Tiers[key] or "Gold",
				Tag = ShopUiConfig.Tags[key],
				Wide = wide,
			}
			local parent: Frame = pads
			if wide then
				if not wideStack then
					wideStack = ShopSkin.stack(list, ShopState.UI, nextOrder())
				end
				parent = wideStack :: Frame
			end
			addCard(false, key, false, nil, function(onBuyCallback)
				return ShopSkin.gymCard(parent, ShopState.UI, data, i, onBuyCallback)
			end)
		else
			warn(`[ShopController] ShopUiConfig.Pads: unknown key {key}`)
		end
	end

	-- PASSES
	header("Passes")
	local passes = ShopSkin.grid(list, ShopState.UI, nextOrder(), 2, ShopState.UI.Heights.Pass)
	for i, key in ipairs(ShopState.S.Passes) do
		local pass = Config.Passes[key]
		if pass and not placed[key] then
			local data: ShopSkin.PassData = {
				Name = pass.Name,
				Icon = ShopState.S.Icons[key] or "",
				Art = ShopUiConfig.Art[key],
				Tier = ShopUiConfig.Tiers[key] or "Blue",
				Tag = ShopUiConfig.Tags[key],
			}
			addCard(true, key, false, nil, function(onBuyCallback)
				return ShopSkin.passCard(passes, ShopState.UI, data, i, onBuyCallback)
			end)
		elseif not pass then
			warn(`[ShopController] Config.Shop.Passes: unknown key {key}`)
		end
	end

	-- 2X boosts: one row of three per boost (10 min / 30 min / 1 hour), the biggest with gold corner brackets
	for _, id in ipairs({ "BoostsFizz", "BoostsWins" }) do
		local keys: { string } = ShopUiConfig.BoostRows[id]
		header(id)
		local grid = ShopSkin.grid(list, ShopState.UI, nextOrder(), math.min(3, #keys), ShopState.UI.Heights.Boost)
		for i, key in ipairs(keys) do
			local product = Config.Products[key]
			if product then
				local data: ShopSkin.BoostData = {
					Label = ShopUiConfig.Short[key] or product.Name,
					Icon = ShopUiConfig.BoostIcons[product.Boost] or ShopState.S.Icons[key] or "",
					Art = ShopUiConfig.Art[key],
					Tier = ShopUiConfig.Tiers[key] or "Blue",
					Brackets = ShopUiConfig.Brackets[key] == true,
				}
				addCard(false, key, true, nil, function(onBuyCallback)
					return ShopSkin.boostCard(grid, ShopState.UI, data, i, onBuyCallback)
				end)
			else
				warn(`[ShopController] ShopUiConfig.BoostRows.{id}: unknown key {key}`)
			end
		end
	end

	-- SERVER BOOST
	local server = Config.Products.ServerBoost
	if server then
		header("Server")
		local serverStack = ShopSkin.stack(list, ShopState.UI, nextOrder())
		local data: ShopSkin.ServerData = {
			Name = string.upper(server.Name),
			Line = ShopState.UI_TEXT.ServerLine,
			Mid = ShopState.UI_TEXT.ServerMid,
			Art = ShopUiConfig.Art.ServerBoost,
			Tier = ShopUiConfig.Tiers.ServerBoost,
		}
		addCard(false, "ServerBoost", true, nil, function(onBuyCallback)
			return ShopSkin.serverCard(serverStack, ShopState.UI, data, 1, onBuyCallback)
		end)
	end

	-- Packs: small cards, three to a row
	local shown: { string } = {}
	for _, key in ipairs(ShopState.S.Packs) do
		local product = Config.Products[key]
		if product and not placed[key] then
			table.insert(shown, key)
		elseif not product then
			warn(`[ShopController] Config.Shop.Packs: unknown key {key}`)
		end
	end
	if #shown > 0 then
		header("Packs")
		local grid = ShopSkin.grid(list, ShopState.UI, nextOrder(), math.min(3, #shown), ShopState.UI.Heights.Boost)
		for i, key in ipairs(shown) do
			local data: ShopSkin.BoostData = {
				Label = ShopUiConfig.Short[key] or Config.Products[key].Name,
				Icon = ShopState.S.Icons[key] or "",
				Art = ShopUiConfig.Art[key],
				Tier = ShopUiConfig.Tiers[key] or "Blue",
			}
			addCard(false, key, true, nil, function(onBuyCallback)
				return ShopSkin.boostCard(grid, ShopState.UI, data, i, onBuyCallback)
			end)
		end
	end
end

return ShopCards
