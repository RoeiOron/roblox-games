--!strict
-- What a rebirth costs and gives.

local Rebirth = {}

-- Rebirth (costs Fizz; resets ONLY Fizz)
-- Fizz has a cap that only rebirths raise; a rebirth costs exactly one full bar.
--   FizzCap(r) = CapBase * CapGrowth ^ r · RebirthCost(r) = FizzCap(r) · RebirthMult(r) = 1 + MultPerRebirth * r
-- ECONOMY: CapGrowth 1.45 -> 1.6 together with gentler bottles (Config.Bottles), so a bar always
-- takes real shaking: shakes per bar = FizzCap(r) / (PerShake x Power x RebirthMult x pets) grows
-- ~10-20% per rebirth. A free player: 1st rebirth ~3 min, r10 ~27 min, r18 ~1.7 h, r22 ~3.3 h, r26 ~6
-- h (L9 ~8 h, ~27 rebirths). Far lane zones need enough rebirths (the NextGoal line says how many).
Rebirth.Rebirth = {
	CapBase = 300,
	CapGrowth = 1.6,
	-- RebirthMult = 1 + 0.5 x r. To keep the game feeling the SAME, FizzCap(r) and every Fizz
	-- price grow by FizzScale(r) = (1 + MultPerRebirth r) / (1 + RefMultPerRebirth r) (= 1.6 at r6, 1.9 at
	-- r40): a bar still takes the same number of shakes. Lane distance / zones / flight pressure use
	-- NormFizz = Fizz / FizzScale, so they are unchanged too. Bottle Prices below are the old ones x
	-- FizzScale at their rebirth.
	MultPerRebirth = 0.5,
	RefMultPerRebirth = 0.25, -- the multiplier per rebirth the Fizz numbers were designed with
	-- CATCH-UP: past rebirth ~25 the cap (x1.6 per rebirth) outran every upgrade (the last bottle / pad
	-- are reached around r40), so a bar went from ~120 shakes at r25 to ~22,000 at r47. RebirthMult(r) now
	-- also has a growing catch-up factor: RebirthMult(r) = (1 + MultPerRebirth r) x CatchUpBase ^ max(0, r
	-- - CatchUpFrom) -> shakes per bar ~65 at r30, ~105 at r40, ~400 at r47 (sim, best gear for the
	-- rebirth). FizzScale (the cap / prices) keeps using the plain 1 + MultPerRebirth r, so the cap is
	-- unchanged. RebirthMult(r) = MultBase ^ r, paired with the 8% per level curve
	-- (FizzPadsConfig.LevelGrowth): bar x2.16 per rebirth vs x1.75 multiplier -> each bar ~1.23x the
	-- shakes of the last at the same gear (base gear: r0 300, r10 3.1K, r20 25K, r40 1.7M shakes; the old
	-- economy: r20 16K, r40 2.5M). MultPerRebirth, RefMultPerRebirth and the CatchUp numbers below are no
	-- longer used.
	MultBase = 7.5, -- UNUSED RebirthMult(r) = 1 + MultPerRebirth x r -- with 25% per level the bar grows g^10 = x9.3 per rebirth; x7.5 keeps a bar ~1.24x the shakes of the last
	CatchUpFrom = 25,
	CatchUpBase = 1.25,
	-- A rebirth also needs Level >= floor(LevelBase + LevelPerRebirth * rebirths).
	-- The level gate is OFF (1 + 0 x r = 1, every player has Level >= 1). It trapped players with a full bar at
	-- "reach level 15" (r8 needed 3 + 1.5 x 8 = 15) while a full bar already stops the Fizz. Set LevelPerRebirth > 0 to bring it back.
	LevelBase = 1,
	LevelPerRebirth = 0,
}

-- Rebirth panel (RebirthController, Window_Rebirth). Heights in px at HUD scale 1; they must add up to the panel's Content
-- height (250): LabelHeight + BarHeight + MultHeight + 2 x LineHeight + ButtonHeight + 5 x Gap.
Rebirth.RebirthUi = {
	Requirement = "Next rebirth needs {need} Fizz",
	RequirementLevel = "Next rebirth needs {need} Fizz + Level {level}", -- only when Config.Rebirth asks for a level above 1
	Progress = "{fizz} / {need} · {pct}",
	MultLine = "Cap {capFrom} → {capTo} · Multiplier {from} → {to}",
	ResetsLine = "🔄 Resets: Fizz",
	KeepsLine = "✅ Keeps: Wins, bottles, pets, passes",
	Button = "♻️ Rebirth",
	ButtonLocked = "NEED {need} MORE FIZZ",
	ButtonLevel = "REACH LEVEL {level}", -- bar full, level too low
	LabelHeight = 26,
	BarHeight = 30,
	MultHeight = 38,
	LineHeight = 28,
	ButtonHeight = 54,
	Gap = 6,
	ButtonTextSize = 26,
	TweenSeconds = 0.15,
	ClickCooldown = 1,
	BarBackColor = Color3.fromRGB(45, 40, 70),
	BarFillColor = Color3.fromRGB(70, 210, 120), -- HUD level-bar green
	BarReadyColor = Color3.fromRGB(255, 205, 50), -- HUD yellow
	MultColor = Color3.fromRGB(255, 205, 50),
	ResetsColor = Color3.fromRGB(255, 130, 130),
	KeepsColor = Color3.fromRGB(150, 255, 150),
	ReadyColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }, -- HUD green (top, bottom)
	LockedColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
}

return Rebirth
