--!strict
-- TeleportScreen: the loading screen shown while teleporting lobby <-> station. Instead of Roblox's
-- grey screen the player reads Dad's radio message (story) and three tips (E key, pranks, ship parts).
-- Static content: scripts do not run inside a teleport GUI, so a fresh lore line is picked whenever
-- the player is about to leave.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local player = Players.LocalPlayer

local LORE = {
	'📡 DAD (radio): "Kiddo, the saucer is wrecked, but the gas station next door is open. Run it like a HUMAN until we can fly home."',
	'📡 DAD (radio): "Five parts and we are out of here. Until then: smile, sell snacks, and never let them see the goo."',
	'📡 DAD (radio): "The humans are suspicious by nature. Do not lick the fuel pump. I mean it this time."',
	'📡 DAD (radio): "I picked up a signal from home. They are listening. Fix the antenna, kiddo."',
}
local TIPS = {
	"🖐 Press E near anything: boxes, pumps, the Alien Screen, the door sign.",
	"🛠 Spend 👽 Alien Points on the 5 ship parts: the saucer flies again.",
	"📢 Prank the humans with the Loudspeaker and the Prank Taser, but too much weird makes them suspicious!",
	"👥 Play with friends: crews earn more and the pranks are much funnier.",
	"🎁 Spin the DAILY GIFT in the lobby every day: the streak makes the prize bigger.",
}

local function halloweenOn(): boolean
	return require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on()
end

local function build(): ScreenGui
	local rng = Random.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TeleportScreen"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1000

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(10, 40, 40), Color3.fromRGB(6, 8, 18))
	grad.Rotation = 90
	grad.Parent = bg

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(0.86, 0, 0, 430)
	card.BackgroundTransparency = 1
	card.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(720, 460)
	limit.Parent = card

	local function label(text: string, y: number, h: number, color: Color3, size: number, wrapped: boolean?): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.new(0, 0, 0, y)
		l.Size = UDim2.new(1, 0, 0, h)
		l.Font = Enum.Font.FredokaOne
		l.TextSize = size
		l.TextColor3 = color
		l.TextWrapped = wrapped == true
		l.TextStrokeTransparency = 0.5
		l.Text = text
		l.Parent = card
		return l
	end
	label("👽⛽ UNDERCOVER ALIENS", 0, 54, Color3.fromRGB(110, 255, 140), 44)
	label("GAS STATION", 52, 40, Color3.fromRGB(255, 255, 255), 30)
	label(LORE[rng:NextInteger(1, #LORE)], 108, 96, Color3.fromRGB(215, 235, 255), 24, true)
	label("DID YOU KNOW?", 220, 28, Color3.fromRGB(255, 205, 70), 22)
	local picks: { string } = {}
	local pool = table.clone(TIPS)
	for _ = 1, 3 do
		table.insert(picks, table.remove(pool, rng:NextInteger(1, #pool)) :: string)
	end
	label(table.concat(picks, "\n"), 250, 130, Color3.fromRGB(235, 240, 245), 19, true)
	if halloweenOn() then
		label(
			"🎃 HALLOWEEN EVENT: trick-or-treaters pay in candy! Spend it on masks at the lobby mirror.",
			388,
			40,
			Color3.fromRGB(255, 150, 60),
			18,
			true
		)
	else
		label("🛸 Loading your gas station...", 394, 30, Color3.fromRGB(160, 175, 190), 20)
	end
	return gui
end

local function refresh()
	pcall(function()
		TeleportService:SetTeleportGui(build())
	end)
end
refresh()
-- a new lore line + tips whenever the player is about to leave (launch countdown, pad, party)
player:GetAttributeChangedSignal("AutoStartAt"):Connect(refresh)
player:GetAttributeChangedSignal("Teleporting"):Connect(refresh)
task.spawn(function()
	while player.Parent do
		task.wait(45)
		refresh()
	end
end)

return nil
