--!strict
-- Draws the faces.

local Faces = {}

-- faces: a cartoon face drawn on the head (SurfaceGui, no image assets), with moods Neutral / Happy /
-- Hurt / Angry / Scared / KO. A short mood (s.faceUntil) wins over the base mood.
local INKC = Color3.fromRGB(25, 25, 32)
local function box(parent: Instance, name: string, size: Vector2, pos: Vector2, color: Color3?, round: boolean?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(size.X, size.Y)
	f.Position = UDim2.fromOffset(pos.X, pos.Y)
	f.BackgroundColor3 = color or INKC
	f.BorderSizePixel = 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
-- an arc (smile: the bottom half of a ring; frown: the top half)
local function arc(parent: Instance, name: string, up: boolean): Frame
	local clip = Instance.new("Frame")
	clip.Name = name
	clip.AnchorPoint = Vector2.new(0.5, 0.5)
	clip.Size = UDim2.fromOffset(34, 11)
	clip.Position = UDim2.fromOffset(50, up and 74 or 76)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Parent = parent
	local ring = Instance.new("Frame")
	ring.Size = UDim2.fromOffset(28, 20)
	ring.Position = UDim2.fromOffset(3, up and -10 or 1)
	ring.BackgroundTransparency = 1
	ring.Parent = clip
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = ring
	local s = Instance.new("UIStroke")
	s.Color = INKC
	s.Thickness = 3.5
	s.Parent = ring
	return clip
end

function Faces.makeFace(d: Model)
	local head = d:FindFirstChild("Head") :: BasePart?
	if not head or head:FindFirstChild("BrainFace") then
		return
	end
	local decal = head:FindFirstChild("face")
	if decal and decal:IsA("Decal") then
		decal.Transparency = 1
	end
	if head:IsA("MeshPart") then
		pcall(function()
			head.TextureID = "" -- (the dummy head's own faint face, under ours)
		end)
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "BrainFace"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(100, 100)
	g.LightInfluence = 1
	g.MaxDistance = 90
	g.ResetOnSpawn = false
	box(g, "EyeL", Vector2.new(9, 13), Vector2.new(35, 44), nil, true)
	box(g, "EyeR", Vector2.new(9, 13), Vector2.new(65, 44), nil, true)
	box(g, "BrowL", Vector2.new(17, 3), Vector2.new(35, 30))
	box(g, "BrowR", Vector2.new(17, 3), Vector2.new(65, 30))
	for _, x in { 35, 65 } do
		for _, r in { 45, -45 } do
			box(g, "X", Vector2.new(15, 3.5), Vector2.new(x, 44)).Rotation = r
		end
	end
	box(g, "Line", Vector2.new(22, 3.5), Vector2.new(50, 74))
	box(g, "O", Vector2.new(11, 13), Vector2.new(50, 75), nil, true)
	arc(g, "Smile", true)
	arc(g, "Frown", false)
	box(g, "Tear", Vector2.new(5, 8), Vector2.new(68, 56), Color3.fromRGB(90, 170, 255), true)
	g.Parent = head
end

local MOODS = {
	-- eye w/h, brows (nil = hidden) {rotL, rotR, y}, mouth, x eyes, tear
	Neutral = { eye = Vector2.new(9, 13), mouth = "Line" },
	Happy = { eye = Vector2.new(10, 9), mouth = "Smile" },
	Hurt = { eye = Vector2.new(13, 3.5), brow = { -16, 16, 31 }, mouth = "Frown", tear = true },
	Angry = { eye = Vector2.new(9, 10), brow = { 22, -22, 33 }, mouth = "Frown" },
	Scared = { eye = Vector2.new(13, 17), brow = { -12, 12, 24 }, mouth = "O" },
	KO = { x = true, mouth = "O" },
}
function Faces.drawFace(d: Model, mood: string)
	local head = d:FindFirstChild("Head")
	local g = head and head:FindFirstChild("BrainFace")
	local m = MOODS[mood]
	if not (g and m) or g:GetAttribute("Mood") == mood then
		return
	end
	g:SetAttribute("Mood", mood)
	for _, c in g:GetChildren() do
		if c:IsA("GuiObject") then
			local n = c.Name
			if n == "EyeL" or n == "EyeR" then
				c.Visible = not m.x
				if m.eye then
					c.Size = UDim2.fromOffset(m.eye.X, m.eye.Y)
				end
			elseif n == "BrowL" or n == "BrowR" then
				c.Visible = m.brow ~= nil
				if m.brow then
					c.Rotation = n == "BrowL" and m.brow[1] or m.brow[2]
					c.Position = UDim2.fromOffset(n == "BrowL" and 35 or 65, m.brow[3])
				end
			elseif n == "X" then
				c.Visible = m.x == true
			elseif n == "Tear" then
				c.Visible = m.tear == true
			elseif n == "Line" or n == "O" or n == "Smile" or n == "Frown" then
				c.Visible = m.mouth == n
			end
		end
	end
end

return Faces
