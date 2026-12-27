--!strict
-- Climbing a trunk.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local ThiefState = require(script.Parent.ThiefState)
type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
type Bully = ThiefState.Bully

local ThiefClimbing = {}

-- climbing: the root is anchored and slides along the trunk surface (up first, then around)
local function climbAnim(b: Bully, on: boolean)
	local hum = b.model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if on then
		if not b.climbTrack and animator then
			local a = Instance.new("Animation")
			a.AnimationId = ThiefState.CLIMB_ANIM
			local ok, t = pcall(animator.LoadAnimation, animator, a)
			if ok and t then
				t.Looped = true
				t.Priority = Enum.AnimationPriority.Action
				b.climbTrack = t
			end
		end
		if b.climbTrack and not b.climbTrack.IsPlaying then
			b.climbTrack:Play(0.2)
		end
	elseif b.climbTrack then
		b.climbTrack:Stop(0.2)
	end
end
local function place(b: Bully, dt: number?)
	local c = b.climb
	local root = ThiefState.rootOf(b.model)
	if not (c and root) then
		return
	end
	local pos = Vector3.new(c.trunk.c.X + math.cos(c.a) * c.R, c.y, c.trunk.c.Z + math.sin(c.a) * c.R)
	local cf = CFrame.lookAt(pos, Vector3.new(c.trunk.c.X, c.y, c.trunk.c.Z))
	if b.tween then
		b.tween:Cancel()
		b.tween = nil
	end
	if dt and dt > 0 then
		local tw = TweenService:Create(root, TweenInfo.new(dt, Enum.EasingStyle.Linear), { CFrame = cf })
		b.tween = tw
		tw:Play()
	else
		root.CFrame = cf
	end
end
function ThiefClimbing.startClimb(b: Bully, trunk: Trunk)
	local root = ThiefState.rootOf(b.model)
	local hum = b.model:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return
	end
	local p = root.Position
	b.climb = {
		trunk = trunk,
		a = math.atan2(p.Z - trunk.c.Z, p.X - trunk.c.X),
		y = p.Y,
		R = trunk.r + 1.3 * b.scale,
		bottom = p.Y,
	}
	hum:MoveTo(p)
	root.Anchored = true
	hum.PlatformStand = true
	climbAnim(b, true)
	place(b, 0.25)
end
function ThiefClimbing.stopClimb(b: Bully)
	if b.tween then
		b.tween:Cancel()
		b.tween = nil
	end
	if not b.climb then
		return
	end
	b.climb = nil
	climbAnim(b, false)
	local root = ThiefState.rootOf(b.model)
	local hum = b.model:FindFirstChildOfClass("Humanoid")
	if root then
		root.Anchored = false
	end
	if hum then
		hum.PlatformStand = false
	end
end
-- move along the trunk toward angle A / height Y; true once there
function ThiefClimbing.climbToward(b: Bully, A: number, Y: number, dt: number): boolean
	local c = b.climb :: Climb
	local step = Config.BullyStat("ClimbSpeed", b.tier) * dt
	Y = math.max(Y, c.bottom)
	local dy = Y - c.y
	if math.abs(dy) > 0.4 then
		c.y += math.clamp(dy, -step, step)
		place(b, dt)
		return false
	end
	local da = ((A - c.a + math.pi) % (math.pi * 2)) - math.pi
	if math.abs(da) > 0.06 then
		local arc = step / c.R
		c.a += math.clamp(da, -arc, arc)
		place(b, dt)
		return false
	end
	return true
end
function ThiefClimbing.releaseFruit(b: Bully)
	if b.fruit and b.fruit.Parent then
		b.fruit:SetAttribute("ThiefTarget", nil)
	end
	b.fruit = nil
	b.pickUntil = nil
end

return ThiefClimbing
