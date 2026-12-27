--!strict
-- Ragdoll for R15 and R6. Every Motor6D except the root joint is disabled and replaced by a
-- BallSocketConstraint at the same joint; each limb gets an invisible welded collider (Humanoid limbs
-- don't collide on their own). While ragdolled, every body part is in Config.Ragdoll.CollisionGroup,
-- which doesn't collide with itself (no self-jitter). Restore puts every Motor6D and collision group
-- back, removes what Apply made and restores the Humanoid.
--
-- API (Apply / Restore, because :Init / :Start are the service lifecycle)
--   Ragdoll.Apply(character, seconds?) -> boolean    seconds = auto-restore after this long (nil = until Restore)
--   Ragdoll.Restore(character)                       safe to call any time
--   Ragdoll.IsRagdolled(character) -> boolean

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)

local R = Config.Ragdoll

local Ragdoll = { Priority = 9 }

type State = {
	token: number,
	humanoid: Humanoid,
	requiresNeck: boolean,
	motors: { Motor6D },
	created: { Instance },
	groups: { [BasePart]: string }, -- original CollisionGroup of every body part
	connection: RBXScriptConnection?,
}

local active: { [Model]: State } = {}
local nextToken = 0

local function isRootJoint(motor: Motor6D, root: BasePart?): boolean
	return root ~= nil and (motor.Part0 == root or motor.Part1 == root)
end

local function addCollider(part: BasePart, created: { Instance })
	local collider = Instance.new("Part")
	collider.Name = "RagdollCollider"
	collider.Size = part.Size * R.ColliderScale
	collider.CFrame = part.CFrame
	collider.Transparency = 1
	collider.CanCollide = true
	collider.CanQuery = false
	collider.CanTouch = false
	collider.Massless = true
	collider.CollisionGroup = R.CollisionGroup
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part
	weld.Part1 = collider
	weld.Parent = collider
	collider.Parent = part
	table.insert(created, collider)
end

function Ragdoll.Restore(character: Model)
	local state = active[character]
	if not state then
		return
	end
	active[character] = nil
	if state.connection then
		state.connection:Disconnect()
	end
	for _, instance in ipairs(state.created) do
		instance:Destroy()
	end
	for _, motor in ipairs(state.motors) do
		if motor.Parent then
			motor.Enabled = true
		end
	end
	for part, group in pairs(state.groups) do
		if part.Parent then
			part.CollisionGroup = group
		end
	end
	local humanoid = state.humanoid
	if humanoid.Parent then
		humanoid.PlatformStand = false
		humanoid.RequiresNeck = state.requiresNeck
	end
end

function Ragdoll.Apply(character: Model, seconds: number?): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	Ragdoll.Restore(character)
	local rootInstance = character:FindFirstChild("HumanoidRootPart")
	local root: BasePart? = if rootInstance and rootInstance:IsA("BasePart") then rootInstance else nil

	nextToken += 1
	local state: State = {
		token = nextToken,
		humanoid = humanoid,
		requiresNeck = humanoid.RequiresNeck,
		motors = {},
		created = {},
		groups = {},
		connection = nil,
	}
	humanoid.RequiresNeck = false -- a disabled Neck must not kill the character

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			state.groups[descendant] = descendant.CollisionGroup
			descendant.CollisionGroup = R.CollisionGroup
		end
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Motor6D") and descendant.Enabled and not isRootJoint(descendant, root) then
			local part0, part1 = descendant.Part0, descendant.Part1
			if part0 and part1 then
				local a0 = Instance.new("Attachment")
				a0.Name = "RagdollA0"
				a0.CFrame = descendant.C0
				a0.Parent = part0
				local a1 = Instance.new("Attachment")
				a1.Name = "RagdollA1"
				a1.CFrame = descendant.C1
				a1.Parent = part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = "RagdollSocket"
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = R.UpperAngle
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = R.TwistLowerAngle
				socket.TwistUpperAngle = R.TwistUpperAngle
				socket.Parent = part1
				table.insert(state.created, a0)
				table.insert(state.created, a1)
				table.insert(state.created, socket)
				descendant.Enabled = false
				table.insert(state.motors, descendant)
				if part1 ~= root then
					addCollider(part1, state.created)
				end
			end
		end
	end

	humanoid.PlatformStand = true
	active[character] = state

	-- the character is gone (respawn / leave): just forget it
	state.connection = character.AncestryChanged:Connect(function(_, parent)
		if parent == nil and active[character] == state then
			active[character] = nil
			if state.connection then
				state.connection:Disconnect()
			end
		end
	end)

	if seconds then
		local token = state.token
		task.delay(seconds, function()
			local current = active[character]
			if current and current.token == token then
				Ragdoll.Restore(character)
			end
		end)
	end
	return true
end

function Ragdoll.IsRagdolled(character: Model): boolean
	return active[character] ~= nil
end

function Ragdoll:Init()
	local ok, err = pcall(function()
		if not PhysicsService:IsCollisionGroupRegistered(R.CollisionGroup) then
			PhysicsService:RegisterCollisionGroup(R.CollisionGroup)
		end
		PhysicsService:CollisionGroupSetCollidable(R.CollisionGroup, R.CollisionGroup, false)
	end)
	if not ok then
		warn(`[Ragdoll] Could not set up collision group {R.CollisionGroup}: {err}`)
	end
end
function Ragdoll:Start() end

return Ragdoll
