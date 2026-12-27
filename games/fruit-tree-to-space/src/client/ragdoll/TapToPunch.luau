--!strict
-- A simpler way to fight: tap a dummy and you walk up and punch it.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)
local MyBody = require(script.Parent.MyBody)
local Fists = require(script.Parent.Fists)
local Hand = require(script.Parent.Hand)

local TapToPunch = {}

-- PUNCH TEST: no Fists tool. Click / tap a dummy (pad: R2) and you walk up to it and punch it. A small
-- "Tap me!" bubble floats over the nearest dummy until your first hit. Moving yourself cancels the
-- walk.
if RC.Lite then
	local walkId = 0
	local tapParams = RaycastParams.new()
	tapParams.FilterType = Enum.RaycastFilterType.Include

	local function dummyAt(pos: Vector2): (Model?, string?)
		local folder = workspace:FindFirstChild("RagdollDummies")
		if not folder then
			return nil
		end
		tapParams.FilterDescendantsInstances = { folder }
		local ray = camera:ScreenPointToRay(pos.X, pos.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, tapParams)
		local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
		while m and m.Parent and m.Parent ~= folder and m.Parent:IsA("Model") do
			m = m.Parent :: Model
		end
		if m and m.Parent == folder then
			local aim = hit
					and hit.Instance.Parent == m
					and hit.Instance.Name ~= "HumanoidRootPart"
					and hit.Instance.Name
				or nil
			return m, aim -- (aim = the body part you clicked: the face = a knockdown)
		end
		-- forgiving on phones: the dummy whose chest is nearest the tap on screen
		local best, bestD = nil, 70
		for _, d in folder:GetChildren() do
			local t = d:IsA("Model") and RagdollState.torsoOf(d)
			if t then
				local sp, onScreen = camera:WorldToScreenPoint(t.Position)
				local dd = (Vector2.new(sp.X, sp.Y) - pos).Magnitude
				if onScreen and dd < bestD then
					best, bestD = d, dd
				end
			end
		end
		return best
	end

	local function moving(): boolean
		local ok, v = pcall(function()
			return MyBody.controls and MyBody.controls:GetMoveVector()
		end)
		return ok and typeof(v) == "Vector3" and v.Magnitude > 0.1
	end

	local function punchTarget(target: Model, aim: string?)
		local char, hum, root = RagdollState.charParts()
		local t = RagdollState.torsoOf(target)
		if not (char and hum and root and t) or hum.Health <= 0 then
			return
		end
		local flat = Vector3.new(t.Position.X - root.Position.X, 0, t.Position.Z - root.Position.Z)
		if flat.Magnitude > RC.LiteTapRange or math.abs(t.Position.Y - root.Position.Y) > 8 then
			return
		end
		walkId += 1
		local id = walkId
		local close = RC.Fist.Reach + 2
		if flat.Magnitude <= close then
			Fists.doPunch(target, aim)
			return
		end
		task.spawn(function()
			local t0 = os.clock()
			while walkId == id and os.clock() - t0 < 2 do
				local _, h, r = RagdollState.charParts()
				local tt = target.Parent and RagdollState.torsoOf(target)
				if not (h and r and tt) or (os.clock() - t0 > 0.15 and moving()) then
					return
				end
				local f = Vector3.new(tt.Position.X - r.Position.X, 0, tt.Position.Z - r.Position.Z)
				if f.Magnitude <= close then
					h:MoveTo(r.Position)
					Fists.doPunch(target, aim)
					return
				end
				h:MoveTo(tt.Position - f.Unit * RC.Fist.Reach)
				task.wait(0.1)
			end
		end)
	end

	-- a quick click / tap = punch; hold it HoldToGrab seconds = the yellow rope (it floats where you
	-- point); let go = throw it by your swing
	local press: { input: InputObject, dummy: Model, pos: Vector2, id: number, aim: string? }? = nil
	local pressId = 0
	local function grabNow(dummy: Model, pos: Vector2)
		local char, hum, root = RagdollState.charParts()
		if not (char and hum and root) or hum.Health <= 0 or RagdollState.holding then
			return
		end
		local t = RagdollState.torsoOf(dummy)
		if not t or (t.Position - root.Position).Magnitude > RC.Hand.Range then
			return
		end
		walkId += 1 -- (no walking up to it: you hold it from where you stand)
		local ray = camera:ScreenPointToRay(pos.X, pos.Y)
		tapParams.FilterDescendantsInstances = { dummy }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, tapParams)
		local part = hit and hit.Instance
		if not (part and part.Parent == dummy and part.Name ~= "HumanoidRootPart") then
			part = t
		end
		local at = hit and hit.Position or (part :: BasePart).Position
		RagdollState.holdDist = math.clamp((at - root.Position).Magnitude, RC.Hand.Distance, RC.Hand.MaxDistance)
		remote:FireServer("Grab", dummy, (part :: BasePart).Name, (part :: BasePart).CFrame:PointToObjectSpace(at))
		RagdollState.punchedOnce = true
	end
	local function startPress(input: InputObject)
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		local d, aim = dummyAt(pos)
		if not d then
			return
		end
		pressId += 1
		local id = pressId
		press = { input = input, dummy = d, pos = pos, id = id, aim = aim }
		if input.UserInputType == Enum.UserInputType.Touch then
			Hand.pointerTouch = input
		end
		task.delay(RC.HoldToGrab, function()
			if press and press.id == id then
				press.grabbing = true
				grabNow(d, Vector2.new(press.input.Position.X, press.input.Position.Y))
			end
		end)
	end
	local function endPress(input: InputObject)
		local p = press
		if not p or p.input ~= input then
			return
		end
		press = nil
		if p.grabbing or RagdollState.holding then
			if RagdollState.holding then
				Hand.dropIt(true) -- let go = throw
			end
		else
			punchTarget(p.dummy, p.aim) -- a quick click / tap = a punch (where you clicked)
		end
		if Hand.pointerTouch == input then
			task.delay(0.05, function()
				if Hand.pointerTouch == input then
					Hand.pointerTouch = nil
				end
			end)
		end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			local char = player.Character
			if char and char:FindFirstChildOfClass("Tool") then
				return -- a toy in your hand (bat / fruit) uses the click itself
			end
			startPress(input)
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			walkId += 1
			Fists.doPunch()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			endPress(input)
		end
	end)

	-- the hint bubble (only on YOUR screen)
	local bubble = Instance.new("BillboardGui")
	bubble.Name = "PunchHint"
	bubble.Size = UDim2.fromOffset(176, 34)
	bubble.StudsOffset = Vector3.new(0, 5.4, 0)
	bubble.LightInfluence = 0
	bubble.AlwaysOnTop = false -- (like the game's other world labels; walls hide it)
	bubble.MaxDistance = RC.LiteHintRange + 15
	bubble.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = INK
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.new(1, 1, 1)
	label.FontFace = Config.FONT
	label.TextScaled = true
	do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = label
		local s = Instance.new("UIStroke")
		s.Color = Color3.new(1, 1, 1)
		s.Thickness = 2
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = label
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 5)
		pad.PaddingBottom = UDim.new(0, 5)
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = label
	end
	label.Parent = bubble
	bubble.Parent = player:WaitForChild("PlayerGui")

	local lastPick = 0
	RunService.RenderStepped:Connect(function()
		if RagdollState.punchedOnce then
			if bubble.Enabled then
				bubble.Enabled = false
			end
			return
		end
		local now = os.clock()
		if now - lastPick > 0.25 then
			lastPick = now
			local _, hum, root = RagdollState.charParts()
			local folder = workspace:FindFirstChild("RagdollDummies")
			local best, bestD = nil, RC.LiteHintRange
			if root and hum and hum.Health > 0 and folder then
				for _, d in folder:GetChildren() do
					local t = d:IsA("Model") and not d:GetAttribute("Ragdolled") and RagdollState.torsoOf(d)
					if t then
						local dd = (t.Position - root.Position).Magnitude
						if dd < bestD then
							best, bestD = t, dd
						end
					end
				end
			end
			bubble.Adornee = best
			bubble.Enabled = best ~= nil
			local last = UserInputService:GetLastInputType()
			if Hand.touchOnly() then
				label.Text = "👊 Tap · ✋ Hold me!"
			elseif last == Enum.UserInputType.Gamepad1 then
				label.Text = "👊 R2"
			else
				label.Text = "👊 Click · ✋ Hold me!"
			end
		end
		if bubble.Enabled then
			bubble.StudsOffset = Vector3.new(0, 3.4 + math.sin(now * 3) * 0.15, 0)
		end
	end)
end

return TapToPunch
