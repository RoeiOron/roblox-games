--!strict
-- Plays short parts of longer animations.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims

local RagdollState = require(script.Parent.RagdollState)

local Animations = {}

-- my animations (long generated clips: we play a slice)
local ANIM = {}
for key, a in A do
	local anim = Instance.new("Animation")
	anim.AnimationId = a.Id
	ANIM[key] = anim
end
Animations.myTracks = {}
function Animations.myTrack(key: string, slot: string?): AnimationTrack?
	local id = slot or key
	if Animations.myTracks[id] then
		return Animations.myTracks[id]
	end
	local _, hum = RagdollState.charParts()
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not (animator and ANIM[key]) then
		return nil
	end
	local ok, tr = pcall(animator.LoadAnimation, animator, ANIM[key])
	if not (ok and tr) then
		return nil
	end
	tr.Priority = Enum.AnimationPriority.Action4
	tr.Looped = false
	Animations.myTracks[id] = tr
	return tr
end

function Animations.playSlice(key: string, from: number, to: number, speed: number, fadeOut: number?)
	local tr = Animations.myTrack(key)
	if not tr then
		return nil
	end
	tr:Play(0.04, 1, speed)
	tr.TimePosition = from
	local stamp = os.clock()
	tr:SetAttribute("Stamp", stamp)
	task.delay((to - from) / speed, function()
		if tr:GetAttribute("Stamp") == stamp and tr.IsPlaying then
			tr:Stop(fadeOut or 0.15)
		end
	end)
	return tr
end

function Animations.stopMyTracks()
	for _, tr in Animations.myTracks do
		if tr.IsPlaying then
			tr:Stop(0.1)
		end
	end
end

return Animations
