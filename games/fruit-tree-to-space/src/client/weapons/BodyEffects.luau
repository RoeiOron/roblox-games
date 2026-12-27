--!strict
-- The puff when a limb comes off.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local remotes = SkyTree:WaitForChild("Remotes")
local ragdollFx = remotes:WaitForChild("RagdollFx") :: RemoteEvent

local WeaponView = require(script.Parent.WeaponView)
local Aiming = require(script.Parent.Aiming)
local WeaponEffects = require(script.Parent.WeaponEffects)

local BodyEffects = {}

-- a chopped limb: a cartoon POOF (white puff + stars); when it grows back
ragdollFx.OnClientEvent:Connect(function(kind: string, pos: any, back: any)
	if kind ~= "Poof" or typeof(pos) ~= "Vector3" then
		return
	end
	if back then
		WeaponEffects.puff(pos, WeaponView.rgb(255, 240, 150), 8, 0.5, 3)
		WeaponEffects.popText(pos + Vector3.new(0, 1.5, 0), "✨", WeaponView.rgb(255, 240, 150), 0.7)
	else
		WeaponEffects.puff(pos, WeaponView.rgb(255, 255, 255), 12, 1, 5)
		WeaponEffects.popText(
			pos + Vector3.new(0, 1.5, 0),
			Aiming.pick({ "POOF!", "CHOP!", "PLOP!" }),
			WeaponView.rgb(255, 255, 255),
			1
		)
		Aiming.sound(Aiming.pick(WeaponView.RC.Sfx.PunchHit), pos, 0.8, 0.8)
	end
end)

return BodyEffects
