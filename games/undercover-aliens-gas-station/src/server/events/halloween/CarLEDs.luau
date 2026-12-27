--!strict
-- CarLEDs: glowing LED strips on every car and truck so they are easy to spot in the dark. Halloween only; edits the in-memory
-- car templates, nothing is saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end
if not require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on() then
	return nil
end
local props = SS:WaitForChild("Props", 10)
local cars = props and props:WaitForChild("Cars", 10)
if not cars then
	return nil
end
local PALETTE = {
	["Green Station Wagon"] = Color3.fromRGB(80, 255, 120),
	["Blue Sedan"] = Color3.fromRGB(60, 200, 255),
	["Red Hatchback"] = Color3.fromRGB(255, 60, 120),
	["Police Car"] = Color3.fromRGB(255, 40, 40),
	["Taxi"] = Color3.fromRGB(255, 220, 40),
	["Blue Pickup"] = Color3.fromRGB(170, 90, 255),
	["Blue Box Truck"] = Color3.fromRGB(255, 130, 20),
}
local function strip(m: Model, cf: CFrame, size: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Name = "LEDStrip"
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
for _, car in cars:GetChildren() do
	if car:IsA("Model") and not car:FindFirstChild("LEDStrip") then
		local color = PALETTE[car.Name] or Color3.fromRGB(80, 220, 255)
		local cf, sz = car:GetBoundingBox()
		local hw, hl = sz.X / 2, sz.Z / 2
		local lowY = -sz.Y / 2 + 1.1
		local roofY = sz.Y / 2 - 0.15
		for _, sx in { -1, 1 } do
			strip(car, cf * CFrame.new(sx * (hw - 0.2), lowY, 0), Vector3.new(0.3, 0.3, sz.Z - 3), color) -- side rocker
			strip(car, cf * CFrame.new(sx * (hw - 0.2), lowY + 1.4, 0), Vector3.new(0.18, 0.18, sz.Z - 5), color) -- beltline
		end
		strip(car, cf * CFrame.new(0, lowY, -hl + 0.2), Vector3.new(sz.X - 1.5, 0.3, 0.3), color) -- front
		strip(car, cf * CFrame.new(0, lowY, hl - 0.2), Vector3.new(sz.X - 1.5, 0.3, 0.3), color) -- back
		if car.Name:find("Truck") then
			-- outline the tall box so the truck reads from far away
			for _, sx in { -1, 1 } do
				strip(car, cf * CFrame.new(sx * (hw - 0.2), roofY, 1.5), Vector3.new(0.3, 0.3, sz.Z - 8), color)
				strip(car, cf * CFrame.new(sx * (hw - 0.2), 0, hl - 0.4), Vector3.new(0.3, sz.Y - 2.5, 0.3), color)
			end
			strip(car, cf * CFrame.new(0, roofY, hl - 0.4), Vector3.new(sz.X - 1, 0.3, 0.3), color)
		end
		local glowPart = strip(car, cf * CFrame.new(0, -sz.Y / 2 + 0.3, 0), Vector3.new(sz.X - 2, 0.1, sz.Z - 4), color)
		glowPart.Transparency = 1
		local l = Instance.new("PointLight")
		l.Name = "LED"
		l.Color = color
		l.Range = 16
		l.Brightness = 1.4
		l.Parent = glowPart
	end
end

return nil
