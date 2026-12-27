--!strict
-- The warning when bugs attack your tree.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local remotes = SkyTree:WaitForChild("Remotes")
local bugsRemote = remotes:WaitForChild("Bugs", 30) :: RemoteEvent?
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local RC = Config.Ragdoll
local rgb = Color3.fromRGB

local ToyParts = require(script.Parent.ToyParts)
local ToySlots = require(script.Parent.ToySlots)
local BatSwing = require(script.Parent.BatSwing)

local BugAlert = {}

-- BUG ATTACK alert: a red banner under the coins with a live count, red glowing screen edges (the
-- middle stays clear), an angry swarm buzz, and YOUR bugs outlined so you see them through the leaves.
local TweenService = game:GetService("TweenService")
local BA = Config.Bugs.Alert or {}
local alertGui = Instance.new("ScreenGui")
alertGui.Name = "SkyTreeBugAlert"
alertGui.ResetOnSpawn = false
alertGui.IgnoreGuiInset = true
alertGui.DisplayOrder = 20
alertGui.Parent = player:WaitForChild("PlayerGui")

local edges = {}
for _, e in
	{
		{ UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 0, 0), 90 },
		{ UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 1, -70), 270 },
		{ UDim2.new(0, 70, 1, 0), UDim2.new(0, 0, 0, 0), 0 },
		{ UDim2.new(0, 70, 1, 0), UDim2.new(1, -70, 0, 0), 180 },
	}
do
	local f = Instance.new("Frame")
	f.Size = e[1]
	f.Position = e[2]
	f.BorderSizePixel = 0
	f.BackgroundColor3 = rgb(255, 25, 25)
	f.BackgroundTransparency = 1
	f.Active = false
	f.Parent = alertGui
	local g = Instance.new("UIGradient")
	g.Rotation = e[3]
	g.Transparency = NumberSequence.new(0, 1)
	g.Parent = f
	table.insert(edges, f)
end

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 80)
banner.Size = UDim2.fromOffset(540, 96)
banner.BackgroundColor3 = rgb(45, 0, 0)
banner.BackgroundTransparency = 0.2
banner.Visible = false
banner.Parent = alertGui
UIKit.corner(banner, 16)
local bannerStroke = UIKit.stroke(banner, rgb(255, 40, 40), 4)
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner
local title = UIKit.label(
	banner,
	"⚠️ BUG ATTACK! ⚠️",
	UDim2.new(1, -16, 0, 52),
	UDim2.fromOffset(8, 2),
	46,
	3,
	rgb(255, 45, 45),
	3
)
local sub = UIKit.label(banner, "", UDim2.new(1, -16, 0, 34), UDim2.fromOffset(8, 56), 26, 3, rgb(255, 255, 255), 2.5)

local buzz = Instance.new("Sound")
buzz.Name = "SwarmBuzz"
buzz.SoundId = BA.Sfx or ""
buzz.Looped = true
buzz.Volume = 0
buzz.Parent = alertGui -- (in the GUI = heard everywhere, not from one spot)

-- your own bugs get a glowing outline you see through branches and leaves
local function markBug(b: Instance)
	if b:IsA("Model") and b:GetAttribute("Owner") == player.UserId and not b:FindFirstChild("MineGlow") then
		local h = Instance.new("Highlight")
		h.Name = "MineGlow"
		h.FillColor = rgb(255, 40, 40)
		h.FillTransparency = 1
		h.OutlineColor = rgb(255, 235, 60)
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Parent = b
	end
end
task.spawn(function()
	while not BatSwing.bugsFolder do
		task.wait(0.5)
	end
	local bf = BatSwing.bugsFolder :: Instance
	for _, b in bf:GetChildren() do
		markBug(b)
	end
	bf.ChildAdded:Connect(function(b)
		task.defer(markBug, b)
	end)
end)

local function aliveCount(): number
	local n = 0
	local t = workspace:GetServerTimeNow()
	for _, b in BatSwing.myBugs() do
		local _, phase = BugPath.State(b, t)
		if phase == "Wait" or phase == "Fly" or phase == "Crawl" or phase == "Eat" then
			n += 1
		end
	end
	return n
end

-- the tree thieves on MY tree that are still standing (BullyService)
local function thievesAlive(): number
	local n = 0
	local f = workspace:FindFirstChild("RagdollDummies")
	for _, d in f and f:GetChildren() or {} do
		local mode = d:GetAttribute("BossMode")
		if
			d:GetAttribute("BossFor") == player.UserId
			and (mode == "Raid" or mode == "Tutorial")
			and not d:GetAttribute("KO")
		then
			n += 1
		end
	end
	return n
end

local alertId = 0
local function bugAlert(count: number, mode: string?)
	local thief = mode == "Thief"
	local xmas = Config.Bully and Config.Bully.Christmas
	if not thief then
		player:SetAttribute("BugsAteWave", 0) -- ("Eat" fx on MY tree count it up)
	end
	alertId += 1
	local id = alertId
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local how = RC.UnifiedBar and (touch and "Tap 🧴 in your bar + HOLD!" or "Pick 🧴 in your bar + HOLD click!")
		or (touch and "Tap 🧴 and HOLD to spray!" or "Press 4 + HOLD click to spray!")
	if thief then
		how = touch and "Tap him to punch, or use your 🏏!" or "Click him to punch, or use your 🏏!"
	end
	local THIEF_TITLE = xmas and "⚠️ NAUGHTY ELVES! ⚠️" or "⚠️ TREE THIEF! ⚠️"
	local thiefWord = xmas and "😈 elf" or "😠 thief"
	local vp = camera.ViewportSize
	local fit = math.clamp(math.min((vp.X - 24) / 560, vp.Y / 760), 0.45, 1)
	banner.Position = UDim2.new(0.5, 0, 0, math.floor(80 * math.max(fit, 0.75)))
	local th = math.floor(70 * math.max(fit, 0.55))
	edges[1].Size, edges[1].Position = UDim2.new(1, 0, 0, th), UDim2.new(0, 0, 0, 0)
	edges[2].Size, edges[2].Position = UDim2.new(1, 0, 0, th), UDim2.new(0, 0, 1, -th)
	edges[3].Size, edges[3].Position = UDim2.new(0, th, 1, 0), UDim2.new(0, 0, 0, 0)
	edges[4].Size, edges[4].Position = UDim2.new(0, th, 1, 0), UDim2.new(1, -th, 0, 0)
	banner.Visible = true
	title.Text = thief and THIEF_TITLE or "⚠️ BUG ATTACK! ⚠️"
	title.TextColor3 = rgb(255, 45, 45)
	sub.Text = thief and string.format("%s x%d stealing your fruit! %s", thiefWord, count, how)
		or string.format("🐛 %d bugs are eating your fruit! %s", count, how)
	bannerScale.Scale = 0.2
	TweenService
		:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
	if buzz.SoundId ~= "" and not thief then
		buzz.Volume = 0
		if not buzz.IsPlaying then
			buzz:Play()
		end
		TweenService:Create(buzz, TweenInfo.new(0.8), { Volume = BA.Volume or 0.8 }):Play()
	end
	task.spawn(function()
		local start = os.clock()
		local doneAt: number? = nil -- (all gone: the green "BUGS GONE!" shows 2.2 s, then it hides)
		while alertId == id do
			local t = os.clock() - start
			local k = (math.sin(t * 10) + 1) / 2
			if not doneAt then
				-- shake + flash for the first seconds, then calmer (still showing the count)
				banner.Rotation = t < 1.4 and math.sin(t * 40) * 4 * (1 - t / 1.4) or 0
				title.TextColor3 = rgb(255, 45, 45):Lerp(rgb(255, 230, 60), t < 3 and k or 0)
				bannerStroke.Color = rgb(255, 40, 40):Lerp(rgb(255, 230, 60), k)
				local edge = t < 3 and (0.35 + 0.5 * (1 - k)) or (0.82 + 0.15 * (1 - k))
				for _, f in edges do
					f.BackgroundTransparency = edge
				end
				if t > 1.6 then
					local alive = thief and thievesAlive() or aliveCount()
					if alive > 0 then
						sub.Text = thief and string.format("%s x%d left! %s", thiefWord, alive, how)
							or string.format("🐛 x%d left! %s", alive, how)
					else
						doneAt = os.clock()
						banner.Rotation = 0
						local eatenThisWave = player:GetAttribute(thief and "ThiefGotAway" or "BugsAteWave") or 0
						if thief and eatenThisWave > 0 then
							title.Text = xmas and "😭 THE ELVES GOT AWAY!" or "😭 THE THIEF GOT AWAY!"
							title.TextColor3 = rgb(255, 120, 60)
							bannerStroke.Color = rgb(255, 120, 60)
							sub.Text = string.format("🍎 x%d stolen. Hit them faster next time!", eatenThisWave)
						elseif thief then
							title.Text = xmas and "✅ ELVES BEATEN!" or "✅ THIEF BEATEN!"
							title.TextColor3 = rgb(120, 255, 120)
							bannerStroke.Color = rgb(120, 255, 120)
							sub.Text = "Grab your fruit back off the ground 🍎"
						elseif eatenThisWave > 0 then
							title.Text = "😭 THEY ATE YOUR FRUIT!"
							title.TextColor3 = rgb(255, 120, 60)
							bannerStroke.Color = rgb(255, 120, 60)
							sub.Text = string.format("🍎 x%d eaten. Spray them faster next time!", eatenThisWave)
						else
							title.Text = "✅ BUGS GONE!"
							title.TextColor3 = rgb(120, 255, 120)
							bannerStroke.Color = rgb(120, 255, 120)
							sub.Text = "Your tree is safe 🌳"
						end
						for _, f in edges do
							f.BackgroundTransparency = 1
						end
						TweenService:Create(buzz, TweenInfo.new(0.8), { Volume = 0 }):Play()
					end
				end
			end
			if (doneAt and os.clock() - doneAt > 2.2) or t > (thief and 130 or 45) then
				break
			end
			task.wait()
		end
		if alertId == id then -- (a newer wave owns the banner otherwise)
			banner.Visible = false
			for _, f in edges do
				f.BackgroundTransparency = 1
			end
			buzz.Volume = 0
			buzz:Stop()
		end
	end)
end

-- a wave on MY tree: the alert, and the bat slot glows and asks for the bat
if bugsRemote then
	bugsRemote.OnClientEvent:Connect(function(kind: string, count: any)
		if kind == "Thief" then
			bugAlert(typeof(count) == "number" and count or 1, "Thief") -- a thief raid (BullyService)
			return
		end
		if kind ~= "Wave" then
			return
		end
		bugAlert(typeof(count) == "number" and count or 8)
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local _, held = ToyParts.toolNamed("Bat")
		local _, sprayHeld = ToyParts.toolNamed("BugSpray")
		if not (held or sprayHeld) then
			ToySlots.note.Text = touch and "🐛 Tap 🧴 and hold to spray!" or "🐛 Press 4 for the 🧴 Bug Spray!"
			ToySlots.note.Visible = true
		end
		local t0 = os.clock()
		ToySlots.glowing = true
		task.spawn(function()
			while os.clock() - t0 < 10 do
				local _, h = ToyParts.toolNamed("Bat")
				local _, h2 = ToyParts.toolNamed("BugSpray")
				if h or h2 then
					break
				end
				local k = (math.sin((os.clock() - t0) * 8) + 1) / 2
				if ToySlots.batStroke then
					ToySlots.batStroke.Color = rgb(255, 225, 40):Lerp(rgb(255, 255, 255), k)
					ToySlots.batStroke.Thickness = 4 + k * 3
				end
				task.wait()
			end
			ToySlots.note.Visible = false
			ToySlots.glowing = false
			ToySlots.refreshHeld()
		end)
	end)
end

return BugAlert
