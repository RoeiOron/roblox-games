--!strict
-- Bills and coins on the counter.

local Util = require(script.Parent.Parent.util.Util)

local RegisterState = require(script.Parent.RegisterState)

local CashPiles = {}

function CashPiles.drawer(open: boolean)
	local tray = (RegisterState.counter :: any).CashRegister.DrawerTray :: Model
	local target = tray:GetAttribute(if open then "OpenCF" else "ClosedCF") :: CFrame?
	if target then
		RegisterState.tweenModel(tray, target, 0.35)
	end
end

-- change piles on the counter: one pile per denomination, same amounts stack
local BILL_COLOR = {
	[100] = Color3.fromRGB(200, 210, 168),
	[500] = Color3.fromRGB(196, 190, 170),
	[1000] = Color3.fromRGB(214, 200, 150),
	[2000] = Color3.fromRGB(186, 206, 160),
}
local PILE_ORDER = { [100] = 0, [500] = 1, [1000] = 2, [2000] = 3, [1] = 0, [5] = 1, [10] = 2, [25] = 3, [50] = 4 }
local function pileSpot(d: number): Vector3
	local base = ((RegisterState.counter :: any).CashRegister.ChangeSpot :: BasePart).Position
	if d >= 100 then
		return base + Vector3.new(0.35, 0, -PILE_ORDER[d] * 0.66)
	end
	return base + Vector3.new(-0.45, 0, -PILE_ORDER[d] * 0.52)
end

function CashPiles.addToPile(d: number)
	local n = RegisterState.pileCount[d] or 0
	RegisterState.pileCount[d] = n + 1
	local at = pileSpot(d)
	if d >= 100 then
		local b = Util.part(
			{
				Name = "ChangeBill",
				Size = Vector3.new(0.5, 0.025, 0.86),
				Color = BILL_COLOR[d] or Color3.fromRGB(200, 210, 168),
				CanCollide = false,
				CanQuery = false,
				CFrame = CFrame.new(at + Vector3.new(0, 0.015 + n * 0.028, 0))
					* CFrame.Angles(0, math.rad(RegisterState.rng:NextNumber(-6, 6)), 0),
			},
			RegisterState.piles
		)
		RegisterState.surfaceLabel(b, "$" .. (d // 100), Color3.fromRGB(40, 70, 40))
	else
		local r = if d == 1 then 0.2 elseif d == 5 then 0.24 elseif d == 10 then 0.18 elseif d == 25 then 0.26 else 0.3
		Util.part(
			{
				Name = "ChangeCoin",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.04, r, r),
				Material = Enum.Material.Metal,
				Color = if d == 1 then Color3.fromRGB(184, 115, 60) else Color3.fromRGB(190, 192, 196),
				CanCollide = false,
				CanQuery = false,
				CFrame = CFrame.new(at + Vector3.new(0, 0.02 + n * 0.042, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			},
			RegisterState.piles
		)
	end
end

function CashPiles.clearPiles()
	RegisterState.piles:ClearAllChildren()
	RegisterState.pileCount = {}
end

return CashPiles
