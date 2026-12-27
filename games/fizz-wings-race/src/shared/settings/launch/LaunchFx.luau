--!strict
-- Edit it here; Config.lua requires it.
return {
	TrailLifetime = 0.5,
	TrailHalfWidth = 1.2, -- studs: trail attachments sit ±this to the sides of the HumanoidRootPart
	TrailLightEmission = 0.5,
	TrailColor = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255)),
	SecretTrailColor = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 180, 60)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 240, 80)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 230, 110)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(80, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 100, 255)),
	}),
	ExplosionRadius = 8, -- visual only: BlastPressure and DestroyJointRadiusPercent are always 0 (no damage)
	LaunchBurstCount = 25, -- fizz puff at the pad on lift-off
	ExplodeBurstCount = 70, -- bottle burst
	BurstSpeed = NumberRange.new(18, 40),
	BurstLifetime = NumberRange.new(0.6, 1.2),
	BurstSize = 0.7,
	BurstSpread = 180, -- degrees (all directions)
	BurstColor = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255)),
	DustCount = 24,
	DustSpeed = NumberRange.new(6, 14),
	DustLifetime = NumberRange.new(0.6, 1.1),
	DustSize = 2.5,
	DustSpread = 80,
	DustColor = ColorSequence.new(Color3.fromRGB(225, 205, 160)),
	FxPartSeconds = 3, -- temporary effect parts are removed after this
	LowFxFactor = 0.3, -- "Reduce effects" multiplies particle counts by this
	ShakeLaunch = { Magnitude = 0.35, Seconds = 0.35 }, -- client camera shake (studs of Humanoid.CameraOffset)
	ShakeExplode = { Magnitude = 1.1, Seconds = 0.55 },
	ChargePitch = NumberRange.new(0.8, 1.6), -- ChargeLoop sound pitch from 0% to max pressure
	ConfettiCount = 40,
	ConfettiSeconds = 1.8, -- average fall time
	ConfettiTimeJitter = 0.3, -- each piece falls ±30% of ConfettiSeconds
	ConfettiDrift = 0.1, -- sideways drift (fraction of screen width)
	ConfettiColors = {
		Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(255, 210, 60),
		Color3.fromRGB(110, 230, 90),
		Color3.fromRGB(90, 170, 255),
		Color3.fromRGB(200, 110, 255),
	},
}
