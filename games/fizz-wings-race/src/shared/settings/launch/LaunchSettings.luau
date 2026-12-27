--!strict
-- Collects the launch files in this folder, plus the fall after a launch.

local LaunchSettings = {}

-- Launch
LaunchSettings.Launch = require(script.Parent.Launch)

-- Launch effects
LaunchSettings.LaunchFx = require(script.Parent.LaunchFx)

-- Launch UI (LaunchController). The look lives in StarterGui.LaunchUI (button, meter, counter) and in
-- MainHUD.Root.BigCard (result card); this block holds sizes, runtime colors and texts.
LaunchSettings.LaunchUi = require(script.Parent.LaunchUi)

-- Ragdoll (Services/Ragdoll)
LaunchSettings.Ragdoll = {
	UpperAngle = 60, -- BallSocketConstraint cone (degrees)
	TwistLowerAngle = -45,
	TwistUpperAngle = 45,
	ColliderScale = 0.7, -- every limb gets an invisible collider this size (Humanoid limbs don't collide on their own)
	CollisionGroup = "Ragdoll", -- ragdoll parts don't collide with each other (no self-jitter), only with the world
}

return LaunchSettings
