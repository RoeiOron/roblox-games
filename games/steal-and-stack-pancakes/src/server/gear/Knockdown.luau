--!strict
-- Knocking a character over, or freezing it in place. Used by gear, hot griddles, players and bots.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)

local Knockdown = {}

-- Fires with the character when a freeze ends, so whoever set its speed can restore it.
local thawedEvent = Instance.new("BindableEvent")
Knockdown.thawed = thawedEvent.Event

local rng = Random.new()
local lastToken = 0 -- a newer knock-down or freeze cancels the end of the older one

local function protect(character: Model, seconds: number)
	local untilT = workspace:GetServerTimeNow() + seconds + GearSettings.KNOCK_GRACE
	if untilT > (tonumber(character:GetAttribute("ProtectedUntil")) or 0) then
		character:SetAttribute("ProtectedUntil", untilT)
	end
end

function Knockdown.isProtected(character: Model?): boolean
	if not character then
		return false
	end
	return (tonumber(character:GetAttribute("ProtectedUntil")) or 0) > workspace:GetServerTimeNow()
end

function Knockdown.isFrozen(character: Model): boolean
	return (character:GetAttribute("FrozenUntil") or 0) > os.time()
end

function Knockdown.isDown(character: Model): boolean
	return (character:GetAttribute("RagdollUntil") or 0) > os.time() or Knockdown.isFrozen(character)
end

local function newToken(character: Model, attribute: string): number
	lastToken += 1
	character:SetAttribute(attribute, lastToken)
	return lastToken
end

local function setStunned(character: Model, untilT: number)
	local player = Players:GetPlayerFromCharacter(character)
	if player then
		player:SetAttribute("StunnedUntil", math.max(untilT, player:GetAttribute("StunnedUntil") or 0))
	end
end

-- Goes limp for `seconds` and falls away from `fromPos`.
function Knockdown.knockOver(character: Model, seconds: number, fromPos: Vector3)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	seconds = math.max(seconds, GearSettings.RAGDOLL_MIN)
	local untilT = os.time() + seconds
	character:SetAttribute("RagdollUntil", untilT)
	protect(character, seconds)
	setStunned(character, untilT)
	local token = newToken(character, "RagdollToken")

	local away = root.Position - fromPos
	local dir = if away.Magnitude > 0.1 then Vector3.new(away.X, 0, away.Z).Unit else Vector3.xAxis
	humanoid.PlatformStand = true
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	root.AssemblyLinearVelocity = dir * GearSettings.HIT_SHOVE + Vector3.new(0, 18, 0)
	root.AssemblyAngularVelocity = dir:Cross(Vector3.yAxis) * rng:NextNumber(8, 12)

	task.delay(seconds, function()
		if humanoid.Parent and character:GetAttribute("RagdollToken") == token then
			character:SetAttribute("RagdollUntil", 0)
			root.AssemblyAngularVelocity = Vector3.zero
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

local function iceBlock(character: Model, root: BasePart, color: Color3): BasePart
	local old = character:FindFirstChild("FreezeBlock")
	if old then
		old:Destroy()
	end
	local block = Instance.new("Part")
	block.Name = "FreezeBlock"
	block.Size = Vector3.new(4.6, 6.4, 3.2)
	block.Color = color
	block.Material = Enum.Material.Ice
	block.Transparency = 0.35
	block.CanCollide = false
	block.CanQuery = false
	block.CanTouch = false
	block.Massless = true
	block.CFrame = root.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = block
	weld.Parent = block
	block.Parent = character
	return block
end

-- Stuck in a block of ice (or syrup) for `seconds`.
function Knockdown.freeze(character: Model, seconds: number, color: Color3)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local untilT = os.time() + seconds
	character:SetAttribute("FrozenUntil", untilT)
	protect(character, seconds)
	setStunned(character, untilT)
	local token = newToken(character, "FreezeToken")
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	root.AssemblyLinearVelocity = Vector3.zero
	local block = iceBlock(character, root, color)

	task.delay(seconds, function()
		block:Destroy()
		if humanoid.Parent and character:GetAttribute("FreezeToken") == token then
			character:SetAttribute("FrozenUntil", 0)
			thawedEvent:Fire(character)
		end
	end)
end

return Knockdown
