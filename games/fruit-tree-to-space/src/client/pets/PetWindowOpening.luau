--!strict
-- Opens the window from a stall or a button, and refreshes it.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local openWindow = ClientEvents.get("OpenWindow")

local PetCards = require(script.Parent.PetCards)
local PetWindow = require(script.Parent.PetWindow)
local GoldenEggEvent = require(script.Parent.GoldenEggEvent)
local EggPage = require(script.Parent.EggPage)
local PetsPage = require(script.Parent.PetsPage)
local IndexPage = require(script.Parent.IndexPage)

local PetWindowOpening: any = {}

-- Open / close
PetWindowOpening.openStall = nil :: Instance?
-- stall = the Egg stall you're at (its Floor attribute: 1 Earth = plot stalls, 2 Sky, 3 Space).
-- nil = opened from the menu's Pets button: only My Pets + Index (eggs are bought AT a stall).
local function open(stall: Instance?)
	PetWindowOpening.openStall = stall
	PetWindow.stallFloor = stall and (stall:GetAttribute("Floor") or 1) or nil
	if stall then -- the tutorial arrow to the Egg stall (Guide "FirstEgg") can stop now
		local hs = remotes:FindFirstChild("HintSeen")
		if hs and not string.find("," .. (PetCards.attr("SeenHints") or "") .. ",", ",FirstEgg,", 1, true) then
			hs:FireServer("FirstEgg")
		end
	end
	PetWindow.viewFloor = PetWindow.stallFloor or PetWindow.viewFloor
	for _, t in PetWindow.slotTabs do
		t.button.Visible = stall ~= nil
	end
	for _, fb in PetWindow.floorButtons do
		fb.button.Visible = stall ~= nil
	end
	-- a Golden Egg event is on: the golden switch shows, and it starts ON
	PetWindow.tabs.Golden.button.Visible = stall ~= nil and GoldenEggEvent.goldenLeft() > 0
	PetWindow.goldMode = PetWindow.tabs.Golden.button.Visible
	if not stall then
		if Config.Eggs[PetWindow.selected] then
			PetWindow.selected = "Helpers"
		end -- (Index stays Index)
	elseif not Config.Eggs[PetWindow.selected] or Config.Eggs[PetWindow.selected].Floor ~= PetWindow.viewFloor then
		PetWindow.selected = Config.FloorEggs(PetWindow.viewFloor)[1]
	end
	openWindow:Fire("Eggs")
	PetWindow.gui.Enabled = true
	PetWindow.selectTab(PetWindow.selected)
	PetsPage.refreshHelpers()
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	local fit = math.clamp(
		math.min((vs.X - 20) / PetWindow.W, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / PetWindow.H),
		0.4,
		1
	)
	PetWindow.winScale.Scale = fit * 0.6
	TweenService
		:Create(
			PetWindow.winScale,
			TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = fit }
		)
		:Play()
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == player and prompt.Name == "EggPrompt" then
		open(prompt:FindFirstAncestor("EggStall"))
	end
end)
openWindow.Event:Connect(function(which)
	if which == "Pets" then
		open(nil)
	elseif which ~= "Eggs" and PetWindow.gui.Enabled then
		PetWindow.gui.Enabled = false
	end
end)
for _, n in { "Coins", "EggBought", "EggCycle", "EggsRestricted", "GoldenBought" } do
	player:GetAttributeChangedSignal(n):Connect(function()
		if PetWindow.gui.Enabled then
			EggPage.refreshEggPage()
		end
	end)
end
-- a new floor visited: its "???" silhouettes turn into the real pets, the goes
player:GetAttributeChangedSignal("FloorsVisited"):Connect(function()
	if PetWindow.gui.Enabled then
		PetWindow.selectTab(PetWindow.selected)
	end
end)
for _, n in { "Helpers", "EquippedHelpers", "HelperLevels", "HelperSlots", "HelperIncome", "CrateValue", "CrateCap" } do
	player:GetAttributeChangedSignal(n):Connect(function()
		if PetWindow.gui.Enabled then
			PetsPage.refreshHelpers()
		end
	end)
end
-- found a new kind: the Index and the egg cards (Secret silhouette -> the real pet) update
player:GetAttributeChangedSignal("PetsFound"):Connect(function()
	if not PetWindow.gui.Enabled then
		return
	end
	if PetWindow.selected == "Index" then
		IndexPage.rebuildIndex()
	elseif Config.Eggs[PetWindow.selected] then
		EggPage.buildEggCards()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		if PetWindow.gui.Enabled then
			-- the golden switch: real countdown; it comes and goes with the Golden Egg event
			local gt = PetWindow.tabs.Golden
			local show = PetWindowOpening.openStall ~= nil and GoldenEggEvent.goldenLeft() > 0
			if show then
				gt.label.Text = "✨ GOLDEN " .. PetCards.clock(GoldenEggEvent.goldenLeft())
			end
			if gt.button.Visible ~= show then
				gt.button.Visible = show
				PetWindow.goldMode = show -- it just came (golden first) or just ended (back to the normal eggs)
				PetWindow.selectTab(PetWindow.selected)
			end
			EggPage.refreshEggPage()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if
				root
				and PetWindowOpening.openStall
				and PetWindowOpening.openStall:IsA("Model")
				and (root.Position - PetWindowOpening.openStall:GetPivot().Position).Magnitude > 34
			then
				PetWindow.gui.Enabled = false
			end
		end
	end
end)

return PetWindowOpening
