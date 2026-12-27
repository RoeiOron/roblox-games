--!strict
-- Arrival: the crew lands on Earth in porta-potties. The first time each player spawns, a
-- booth (ServerStorage.ArrivalBooth: Body, Roof, Door; base centre = pivot, door toward -Z)
-- falls from the sky onto Markers.BoothLanding, hits the ground with dust + a camera shake,
-- the door swings open and the alien steps out. Booths stay on the map afterwards.
-- Clients get remote "Arrival": {stage="start"|"impact"|"out", ...} for the camera work.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: this script only runs at the gas station
end

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local remote = remotes:FindFirstChild("Arrival") :: RemoteEvent?
if not remote then
	local r = Instance.new("RemoteEvent")
	r.Name = "Arrival"
	r.Parent = remotes
	remote = r
end
local Remote = remote :: RemoteEvent

local template = ServerStorage:WaitForChild("ArrivalBooth") :: Model
local CrewProgress = require(script.Parent.Parent.crew.CrewProgress)
local Funnel = require(script.Parent.Parent.analytics.Funnel)
local station = workspace:WaitForChild("Station")
local landing = (station:WaitForChild("Markers") :: Folder):WaitForChild("BoothLanding") :: BasePart

local FALL_HEIGHT = 420
local FALL_TIME = 1.7
local SPACING = 7 -- extra booths line up beside the first

-- the booth is placed by the centre of its base, whatever the template's pivot is
local baseOffset: CFrame
do
	local bcf, bsize = template:GetBoundingBox()
	baseOffset = template:GetPivot():ToObjectSpace(bcf * CFrame.new(0, -bsize.Y / 2, 0))
end
local function placeBooth(booth: Model, base: CFrame)
	booth:PivotTo(base * baseOffset:Inverse())
end

local booths = Instance.new("Folder")
booths.Name = "Booths"
booths.Parent = station

local arrived: { [Player]: boolean } = {}
local used = 0

local function dust(at: Vector3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.new(6, 0.5, 6)
	p.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(176, 140, 104))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.4, 2.6)
	e.Speed = NumberRange.new(14, 26)
	e.SpreadAngle = Vector2.new(180, 8)
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Drag = 3
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 0
	e.LightInfluence = 1
	e.Parent = p
	local bits = e:Clone()
	bits.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bits.Color = ColorSequence.new(Color3.fromRGB(120, 96, 70))
	bits.Size = NumberSequence.new(0.35)
	bits.Speed = NumberRange.new(18, 34)
	bits.SpreadAngle = Vector2.new(60, 60)
	bits.Acceleration = Vector3.new(0, -60, 0)
	bits.Lifetime = NumberRange.new(0.6, 1)
	bits.Parent = p
	p.Parent = workspace
	e:Emit(70)
	bits:Emit(40)
	task.delay(4, function()
		p:Destroy()
	end)
end

local function openDoor(door: BasePart, open: boolean)
	local hinge = door:GetAttribute("Hinge") :: CFrame?
	if not hinge then
		hinge = door.CFrame * CFrame.new(-door.Size.X / 2, 0, 0)
		door:SetAttribute("Hinge", hinge)
		door:SetAttribute("Closed", door.CFrame)
	end
	local closed = door:GetAttribute("Closed") :: CFrame
	local h = hinge :: CFrame
	local rel = h:ToObjectSpace(closed)
	local v = Instance.new("NumberValue")
	v.Value = if open then 0 else 1
	v.Changed:Connect(function(a)
		door.CFrame = h * CFrame.Angles(0, math.rad(-105) * a, 0) * rel
	end)
	local tw = TweenService:Create(
		v,
		TweenInfo.new(if open then 0.45 else 0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Value = if open then 1 else 0 }
	)
	tw:Play()
	tw.Completed:Connect(function()
		v:Destroy()
	end)
end

-- new players first watch the story intro (Client.Intro, ~35 s, skippable); the booth falls when it ends
local introWait: { [Player]: boolean } = {}
local introSkipped: { [Player]: boolean } = {}
Remote.OnServerEvent:Connect(function(plr, msg)
	if type(msg) == "table" and msg.stage == "introDone" and introWait[plr] then
		introWait[plr] = nil
		introSkipped[plr] = msg.skipped == true
	end
end)
local function waitIntro(plr: Player, root: BasePart): boolean
	local t0 = os.clock()
	while plr.Parent and plr:GetAttribute("IntroSeen") == nil and os.clock() - t0 < 8 do
		task.wait(0.2)
	end
	if plr:GetAttribute("IntroSeen") ~= false then
		return false
	end
	root.Anchored = true -- stand still while the intro plays
	introWait[plr] = true
	Remote:FireClient(plr, { stage = "intro" })
	local t1 = os.clock()
	while plr.Parent and introWait[plr] and os.clock() - t1 < 90 do
		task.wait(0.2)
	end
	introWait[plr] = nil
	if plr.Parent then
		CrewProgress.markIntro(plr)
		Funnel.step(plr, "intro")
		if introSkipped[plr] then
			Funnel.event(plr, "IntroSkipped")
		end
	end
	introSkipped[plr] = nil
	return true
end

local function drop(plr: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	local watched = waitIntro(plr, root)
	if not plr.Parent or not char.Parent then
		return
	end
	if watched then
		-- the intro ended with our saucer crashed behind the station: start next to the wreck
		local site = station:FindFirstChild("CrashSite")
		local mk = site and site:FindFirstChild("CrashSpawn") :: BasePart?
		if mk then
			char:PivotTo(mk.CFrame * CFrame.new(0, 3.2, 0))
		end
		root.Anchored = false
		Remote:FireClient(plr, { stage = "out" })
		return
	end
	local spot = landing.CFrame * CFrame.new(-used * SPACING, 0, 0)
	used += 1
	-- park the alien inside the booth (hidden under the pad) until the door opens
	root.Anchored = true
	char:PivotTo(spot * CFrame.new(0, -12, 0))

	local booth = template:Clone()
	booth.Name = "Booth_" .. plr.Name
	local startCf = spot * CFrame.new(0, FALL_HEIGHT, 0) * CFrame.Angles(0, math.rad(25), 0)
	placeBooth(booth, startCf)
	booth.Parent = booths

	local outward = spot:VectorToWorldSpace(Vector3.new(0, 0, -1))
	Remote:FireClient(plr, { stage = "start", spot = spot.Position, outward = outward, fall = FALL_TIME })
	task.wait(0.9) -- let the camera settle on the landing spot

	local alpha = Instance.new("NumberValue")
	alpha.Changed:Connect(function(a)
		local pos = startCf.Position:Lerp(spot.Position, a)
		local rot = startCf.Rotation:Lerp(spot.Rotation, math.min(1, a * 1.15))
		placeBooth(booth, CFrame.new(pos) * rot)
	end)
	local tw = TweenService:Create(
		alpha,
		TweenInfo.new(FALL_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Value = 1 }
	)
	tw:Play()
	tw.Completed:Wait()
	alpha:Destroy()
	placeBooth(booth, spot)

	dust(spot.Position)
	Remote:FireAllClients({ stage = "impact", pos = spot.Position })
	-- little bounce
	placeBooth(booth, spot * CFrame.Angles(math.rad(3), 0, 0))
	task.wait(0.08)
	placeBooth(booth, spot)

	task.wait(0.9)
	local door = booth:FindFirstChild("Door") :: BasePart?
	if door then
		openDoor(door, true)
	end
	task.wait(0.35)
	if char.Parent and root.Parent then
		-- step out, then turn toward the store so the camera isn't stuck behind the booth
		local out = spot.Position + outward * 4.5 + Vector3.new(0, 3.2, 0)
		local door = (station :: any).Markers:FindFirstChild("DoorOutside")
		local target = if door then Vector3.new(door.Position.X, out.Y, door.Position.Z) else out + outward
		char:PivotTo(CFrame.lookAt(out, target))
		root.Anchored = false
	end
	Remote:FireClient(plr, { stage = "out" })
	task.wait(2.2)
	if door then
		openDoor(door, false)
	end
end

local function onPlayer(plr: Player)
	plr.CharacterAdded:Connect(function(char)
		if arrived[plr] then
			return
		end
		arrived[plr] = true
		task.spawn(drop, plr, char)
	end)
	if plr.Character and not arrived[plr] then
		arrived[plr] = true
		task.spawn(drop, plr, plr.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end
Players.PlayerRemoving:Connect(function(plr)
	arrived[plr] = nil
end)

return nil
