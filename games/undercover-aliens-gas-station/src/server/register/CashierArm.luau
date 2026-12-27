--!strict
-- The arm that hands things over.

local RegisterState = require(script.Parent.RegisterState)
type Item = { product: string, price: number, part: BasePart?, scanned: boolean }
type Sale = RegisterState.Sale

local CashierArm = {}

-- the customer's arm: held out with the cash / card, or back down
function CashierArm.armDown(s: Sale)
	if s.held then
		s.held:Destroy()
		s.held = nil
	end
	if s.lower then
		s.lower()
		s.lower = nil
	end
end

-- raise a customer's left arm forward (their left = the basket side, so the register monitor doesn't
-- hide what they hold); returns the function that lowers it again. Customer rigs use
-- either Motor6D joints (rotate C0) or the newer AnimationConstraint joints (rotate Attachment0);
-- the walk / idle animations still play on top through Transform.
local LIFT = CFrame.Angles(math.rad(80), 0, 0) -- held out in front, just above the waist-high counter
function CashierArm.raiseArm(model: Model): (() -> ())?
	local arm = model:FindFirstChild("LeftUpperArm")
	local joint = arm and arm:FindFirstChild("LeftShoulder")
	if joint and joint:IsA("Motor6D") then
		local c0 = joint.C0
		joint.C0 = c0 * LIFT
		return function()
			if joint.Parent then
				joint.C0 = c0
			end
		end
	elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 then
		local att = joint.Attachment0 :: Attachment
		local cf = att.CFrame
		att.CFrame = cf * LIFT
		return function()
			if att.Parent then
				att.CFrame = cf
			end
		end
	end
	return nil
end

return CashierArm
