--!strict
-- How to play.

local UI = require(script.Parent.Parent.UI)

type Card =
	{ key: string, card: Frame, qty: TextLabel, lock: Frame?, productId: string?, kind: string, plus: TextButton }

local Desktop = require(script.Parent.Desktop)
local Windows = require(script.Parent.Windows)

local HelpApp = {}

-- HELP
local helpWin =
	Windows.makeWindow("Help", "How To Play", "❓", Color3.fromRGB(90, 96, 110), Color3.fromRGB(50, 54, 62), false)
helpWin.info.Visible = false
helpWin.body.Size = UDim2.new(1, -32, 1, -144)
local hs = UI.make(
	"ScrollingFrame",
	{
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 10,
		ZIndex = 12,
	},
	helpWin.body
)
Desktop.text({
	Size = UDim2.new(1, -16, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextSize = 24,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	RichText = true,
	ZIndex = 13,
	Text = table.concat({
		"<b>YOU ARE ALIENS.</b> Run this gas station, act human, and study the humans.",
		"",
		"<b>STOCK</b> — Order boxes in the Shop. The van drops them at the back door. Carry a box to a shelf and hold <b>Stock shelf</b>. Throw empty boxes in the dumpster.",
		"<b>OPEN</b> — Flip the sign on the front door to open the store.",
		"<b>REGISTER</b> — Tap each item to scan it. <b>Cash:</b> build the exact change. <b>Card:</b> type the exact total.",
		"<b>FUEL</b> — Take the nozzle, attach it to the car, pick the fuel the driver wants, HOLD to the line, hang up, grab the cash. Low tank? Order jerry cans and pour them into the pump.",
		"<b>STAY HIDDEN</b> — You leak green goo as you walk around. A human who sees it: +5 suspicion. Alien tech you install adds permanent (striped) suspicion; Memory Fog takes it off. Every sale calms the meter. Full meter = agents raid you.",
		"<b>KEEP IT CLEAN</b> — Humans litter in the shop and on the lot, and it's all trashed again every morning. Pick trash up into your bag (6 pieces). Scrub mud and oil stains with a sponge boot. Mess costs reputation while you're open.",
		"<b>RESEARCH</b> — Trash goes in the Recycler for Alien Points. The dumpster just takes it.",
		"<b>PHOTOS</b> — Buy the Camera (Alien app): every crew member gets one in their hotbar (press its slot to hold it). Every day 3 traits are wanted (a hair, a top and a pants colour); humans who have one get a red 📷. Aim (hold right-click or 🎯) and shoot (click or 📸): 35+ Alien Points a trait, more when close and centred. A human who sees you shoot: +10 suspicion. The Say Cheese Sign and the Photobooth help.",
		"<b>SHIP</b> — Your saucer is wrecked. Part 1 is next to the crash; parts 2-5 are in the Alien app (Ship Repair). Fix it all and see who answers the signal…",
		"<b>INVASION</b> — The Invasion missions (stage 1 of 4) come in a future update. Keep researching!",
	}, "\n"),
}, hs)

return HelpApp
