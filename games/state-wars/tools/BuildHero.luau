--!strict
-- Studio-only: build one hero/upgrade statue from Config into ReplicatedStorage.HeroModels and onto the showcase stage.
-- usage: require(game.ServerStorage.Tools.BuildHero:Clone())("Nobu")   (or "Up_StartUnits")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
return function(id: string)
	local tmp = game.ReplicatedStorage.Shared:Clone()
	local Config = require(ReplicatedStorage.Shared.settings)
	local HeroBuilder = require(game.ServerStorage.Tools.HeroBuilder:Clone())
	local look = if string.sub(id, 1, 3) == "Up_" then Config.UpgradeLooks[string.sub(id, 4)] else Config.HeroLooks[id]
	assert(look, "no look for " .. id)
	local d = Instance.new("HumanoidDescription")
	d.HatAccessory = look.hats or ""
	d.FaceAccessory = look.face or ""
	d.BackAccessory = look.back or ""
	d.ShouldersAccessory = look.shoulder or ""
	d.NeckAccessory = look.neck or ""
	d.WaistAccessory = look.waist or ""
	d.HeadColor = look.head
	d.TorsoColor = look.torso
	d.LeftArmColor = look.arms
	d.RightArmColor = look.arms
	d.LeftLegColor = look.legs
	d.RightLegColor = look.legs
	if look.faceId then
		d.Face = look.faceId
	end
	local pose = {}
	for joint, deg in Config.HeroPoses[look.pose] or {} do
		pose[joint] = CFrame.Angles(math.rad(deg[1]), math.rad(deg[2]), math.rad(deg[3]))
	end
	local function clean(m)
		for _, x in m:GetDescendants() do
			if
				x:IsA("WrapTarget")
				or x:IsA("NoCollisionConstraint")
				or x:IsA("JointInstance")
				or x:IsA("HumanoidDescription")
				or x:IsA("Animator")
			then
				x:Destroy()
			end
		end
	end
	local store = game.ReplicatedStorage:FindFirstChild("HeroModels") or Instance.new("Folder")
	store.Name = "HeroModels"
	store.Parent = game.ReplicatedStorage
	local m = HeroBuilder.build(d, id, pose)
	m:PivotTo(CFrame.new(0, 3, 0))
	local old = store:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	m.Parent = store
	task.wait(0.3)
	clean(m)
	local stage = workspace:FindFirstChild("HeroShowcase")
	if stage then
		for _, c in stage:GetChildren() do
			if string.sub(c.Name, 1, 5) == "Hero_" then
				c:Destroy()
			end
		end
		local copy = m:Clone()
		copy.Name = "Hero_" .. id
		copy:PivotTo(CFrame.new(5000, 4.15, 0) * CFrame.Angles(0, math.rad(180), 0))
		copy.Parent = stage
		task.wait(0.3)
		clean(copy)
	end
	tmp:Destroy()
	return m
end
