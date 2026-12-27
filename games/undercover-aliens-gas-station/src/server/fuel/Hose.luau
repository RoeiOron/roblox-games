--!strict
-- The hose between a pump and a hand or a car.

local FuelState = require(script.Parent.FuelState)
type Pump = FuelState.Pump

local Hose = {}

-- Hose

function Hose.handAttachment(plr: Player): Attachment?
	local char = plr.Character
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	if not hand then
		return nil
	end
	local a = hand:FindFirstChild("HoseAtt") :: Attachment?
	if not a then
		a = Instance.new("Attachment")
		a.Name = "HoseAtt"
		a.Parent = hand
	end
	return a
end

function Hose.setHose(p: Pump, to: Attachment?)
	p.beam.Attachment1 = to
	p.beam.Enabled = to ~= nil
	p.holster.Transparency = 1
end

return Hose
