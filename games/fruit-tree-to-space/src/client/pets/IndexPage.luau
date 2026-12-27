--!strict
-- Every pet, found or not, and the bonus for finding them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local PetCards = require(script.Parent.PetCards)
local PetPictures = require(script.Parent.PetPictures)
local PetWindow = require(script.Parent.PetWindow)
local EggPage = require(script.Parent.EggPage)

local IndexPage = {}

-- INDEX page: every pet there is, by floor (+ the Mystery Fruit exclusives), and a
-- GOLDEN Index with the golden ones. Never found = a dark "???" silhouette. The more you
-- find, the more your helpers earn (Config.Index: the two bonuses add up).
IndexPage.indexPage = Instance.new("Frame")
IndexPage.indexPage.BackgroundTransparency = 1
IndexPage.indexPage.Size = UDim2.fromScale(1, 1)
IndexPage.indexPage.Visible = false
IndexPage.indexPage.Parent = PetWindow.body
local indexInfo = PetCards.label(
	IndexPage.indexPage,
	"",
	UDim2.new(1, -300, 0, 28),
	UDim2.fromOffset(14, 6),
	24,
	PetCards.rgb(255, 230, 140)
)
indexInfo.TextXAlignment = Enum.TextXAlignment.Left
local indexNext = PetCards.label(
	IndexPage.indexPage,
	"",
	UDim2.new(1, -300, 0, 20),
	UDim2.fromOffset(14, 34),
	18,
	PetCards.rgb(190, 230, 255)
)
indexNext.TextXAlignment = Enum.TextXAlignment.Left
local idxPetsBtn = PetCards.button(
	IndexPage.indexPage,
	"📖 Pets",
	PetCards.rgb(255, 170, 30),
	UDim2.fromOffset(124, 44),
	UDim2.new(1, -276, 0, 6),
	20
)
idxPetsBtn.Name = "IndexPets"
local idxGoldBtn = PetCards.button(
	IndexPage.indexPage,
	"✨ Golden",
	Config.GoldenEgg.Color,
	UDim2.fromOffset(136, 44),
	UDim2.new(1, -144, 0, 6),
	20
)
idxGoldBtn.Name = "IndexGolden"
local barBack = Instance.new("Frame")
barBack.Position = UDim2.fromOffset(14, 60)
barBack.Size = UDim2.new(1, -28, 0, 14)
barBack.BackgroundColor3 = PetCards.rgb(40, 42, 62)
barBack.Parent = IndexPage.indexPage
PetCards.corner(barBack, 7)
PetCards.stroke(barBack, PetCards.INK, 2)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = Color3.new(1, 1, 1)
barFill.Parent = barBack
PetCards.corner(barFill, 7)
local barGradient = Instance.new("UIGradient")
barGradient.Color = PetCards.RAINBOW
barGradient.Parent = barFill
local indexList = Instance.new("ScrollingFrame")
indexList.BackgroundTransparency = 1
indexList.BorderSizePixel = 0
indexList.Position = UDim2.fromOffset(10, 82)
indexList.Size = UDim2.new(1, -20, 1, -90)
indexList.ScrollBarThickness = 8
indexList.AutomaticCanvasSize = Enum.AutomaticSize.Y
indexList.CanvasSize = UDim2.new()
indexList.Parent = IndexPage.indexPage
do
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = indexList
end

-- where a pet comes from, for its card: the egg with its best chance, or the Mystery Fruit
local function oddsText(hk: string): string
	local h = Config.Helpers[hk]
	if h.Source == "Mystery" then
		for _, r in Config.MysteryFruit.Rewards do
			if r.Pet == hk then
				return r.Pct .. "% · Mystery Fruit"
			end
		end
		return "Mystery Fruit"
	end
	local bestEgg, best = nil, 0
	for _, ek in Config.EggOrder do
		local egg = Config.Eggs[h.Golden and ("Gold_" .. ek) or ek]
		local p = egg and EggPage.eggOdds(egg)[hk]
		if p and p > best then
			bestEgg, best = egg, p
		end
	end
	return bestEgg and (best .. "% · " .. bestEgg.Name) or ""
end

local indexBuiltFor: string? = nil
function IndexPage.rebuildIndex()
	local foundStr = PetCards.attr("PetsFound") or ""
	local sig = foundStr .. "|" .. (PetCards.attr("FloorsVisited") or "") .. "|" .. tostring(PetWindow.indexGolden)
	if indexBuiltFor == sig then
		return
	end -- nothing new: keep the cards
	indexBuiltFor = sig
	for _, c in indexList:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local found = PetCards.foundSet()
	local count, total = Config.IndexCount(foundStr, PetWindow.indexGolden), Config.IndexTotal(PetWindow.indexGolden)
	local bonus = Config.IndexBonus(count, PetWindow.indexGolden)
	indexInfo.Text = string.format(
		"%s Found %d / %d  ·  helpers +%d%%",
		PetWindow.indexGolden and "✨" or "📖",
		count,
		total,
		math.floor(bonus * 100 + 0.5)
	)
	local nextNeed, nextBonus
	for _, r in (PetWindow.indexGolden and Config.Index.GoldenRewards or Config.Index.Rewards) do
		local need = r.All and total or r.Found
		if count < need and (not nextNeed or need < nextNeed) then
			nextNeed, nextBonus = need, r.Bonus
		end
	end
	indexNext.Text = nextNeed
			and string.format(
				"Find %d more → helpers +%d%%  (both Index bonuses add up)",
				nextNeed - count,
				math.floor(nextBonus * 100 + 0.5)
			)
		or "🏆 You found them ALL!"
	barFill.Size = UDim2.fromScale(math.clamp(count / math.max(total, 1), 0, 1), 1)
	barGradient.Color = PetWindow.indexGolden
			and ColorSequence.new(PetCards.rgb(255, 240, 150), PetCards.rgb(255, 170, 20))
		or PetCards.RAINBOW
	idxPetsBtn.BackgroundColor3 = PetWindow.indexGolden and PetCards.rgb(120, 95, 50) or PetCards.rgb(255, 170, 30)
	idxGoldBtn.BackgroundColor3 = PetWindow.indexGolden and Config.GoldenEgg.Color or PetCards.rgb(125, 105, 45)
	for gi, g in Config.IndexGroups(PetWindow.indexGolden) do
		local lockedFloor = g.floor ~= nil and not PetWindow.floorVisited(g.floor)
		local t = PetCards.label(
			indexList,
			g.title .. (lockedFloor and "  🔒 visit this floor to unlock its eggs" or ""),
			UDim2.new(1, -10, 0, 30),
			UDim2.new(),
			26,
			PetCards.rgb(255, 235, 120)
		)
		t.LayoutOrder = gi * 2 - 1
		t.TextXAlignment = Enum.TextXAlignment.Left
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.new(1, -10, 0, 0)
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.LayoutOrder = gi * 2
		holder.Parent = indexList
		local gg = Instance.new("UIGridLayout")
		gg.CellSize = UDim2.fromOffset(134, 176)
		gg.CellPadding = UDim2.fromOffset(8, 8)
		gg.SortOrder = Enum.SortOrder.LayoutOrder
		gg.Parent = holder
		for i, hk in g.keys do
			local h = Config.Helpers[hk]
			local has = found[hk] == true
			local card = Instance.new("Frame")
			card.LayoutOrder = i
			card.BackgroundColor3 = has and Color3.new(1, 1, 1) or PetCards.rgb(45, 45, 62)
			card.Parent = holder
			PetCards.corner(card, 12)
			PetCards.stroke(
				card,
				has and (h.Golden and Config.GoldenPet.Color or PetCards.INK) or PetCards.rgb(85, 85, 110),
				3
			)
			if has then
				PetCards.rarityGradient(card, h.Rarity)
			end
			PetPictures.petViewport(card, hk, UDim2.new(1, -8, 0, 98), UDim2.fromOffset(4, 4), 0.6, not has)
			PetCards.label(card, has and h.Name or "???", UDim2.new(1, -8, 0, 24), UDim2.new(0, 4, 1, -72), 20)
			PetCards.label(
				card,
				h.Rarity == "Secret" and "SECRET" or h.Rarity,
				UDim2.new(1, -8, 0, 18),
				UDim2.new(0, 4, 1, -46),
				16,
				Config.Rarities[h.Rarity].Color
			)
			local o = PetCards.label(
				card,
				oddsText(hk),
				UDim2.new(1, -8, 0, 16),
				UDim2.new(0, 4, 1, -24),
				12,
				PetCards.rgb(225, 225, 240)
			)
			o.TextWrapped = true
		end
	end
end
idxPetsBtn.Activated:Connect(function()
	PetWindow.indexGolden = false
	PetWindow.selectTab("Index")
end)
idxGoldBtn.Activated:Connect(function()
	PetWindow.indexGolden = true
	PetWindow.selectTab("Index")
end)

return IndexPage
