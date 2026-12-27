--!strict
-- One name for all the shop looks. The parts are in skin/.

local Basics = require(script.Parent.skin.Basics)
local RainbowBorder = require(script.Parent.skin.RainbowBorder)
local WindowStyle = require(script.Parent.skin.WindowStyle)
local Cards = require(script.Parent.skin.Cards)
local Prices = require(script.Parent.skin.Prices)
local Ribbons = require(script.Parent.skin.Ribbons)
local GymCards = require(script.Parent.skin.GymCards)
local PassCards = require(script.Parent.skin.PassCards)
local Badges = require(script.Parent.skin.Badges)

local RewardCards = require(script.Parent.skin.RewardCards)
local StageRows = require(script.Parent.skin.StageRows)
export type DayParts = RewardCards.DayParts
export type StageRowData = StageRows.StageRowData

local Skin = {}

Skin.text = Basics.text
Skin.art = Basics.art
Skin.setActive = RainbowBorder.setActive
Skin.rainbowBorder = RainbowBorder.rainbowBorder
Skin.studs = WindowStyle.studs
Skin.styleWindow = WindowStyle.styleWindow
Skin.dress = WindowStyle.dress
Skin.scroll = WindowStyle.scroll
Skin.section = WindowStyle.section
Skin.grid = WindowStyle.grid
Skin.stack = WindowStyle.stack
Skin.card = Cards.card
Skin.coin = Cards.coin
Skin.priceButton = Prices.priceButton
Skin.flatPrice = Prices.flatPrice
Skin.setPrice = Prices.setPrice
Skin.tag = Ribbons.tag
Skin.rays = Ribbons.rays
Skin.brackets = Ribbons.brackets
Skin.ribbon = Ribbons.ribbon
Skin.gymCard = GymCards.gymCard
Skin.passCard = PassCards.passCard
Skin.boostCard = PassCards.boostCard
Skin.bundleRow = PassCards.bundleRow
Skin.serverCard = PassCards.serverCard
Skin.bigButton = RewardCards.bigButton
Skin.bar = RewardCards.bar
Skin.rewardPanel = RewardCards.rewardPanel
Skin.dayCard = RewardCards.dayCard
Skin.goRow = StageRows.goRow
Skin.stageRow = StageRows.stageRow
Skin.pill = Badges.pill
Skin.priceBadge = Badges.priceBadge

return Skin
