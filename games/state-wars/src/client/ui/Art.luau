--!strict
-- Pictures of generals, units, bases and currencies, cut from image sheets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Art = {}

local CELL = 256
local WHITE = Color3.new(1, 1, 1)
local LOCKED = Color3.fromRGB(150, 172, 214) -- silhouettes of items not found yet

local function atlas(name: string): string
	return (Config.Art :: any)[name] or "rbxassetid://0"
end

-- a profile picture (Config.Pics, circles pre-cut in the atlas); "" / nil = the player's Roblox avatar head
function Art.pic(parent: Instance, id: string?, userId: number?): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = "Pic"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.ScaleType = Enum.ScaleType.Fit
	local c = if id and id ~= "" then Config.Pics.cells[id] else nil
	local plain = nil
	if id and string.sub(id, 1, 2) == "c_" then
		for _, e in Config.Pics.Plain do
			if e.id == id then
				plain = e.c
			end
		end
	end
	if c then
		img.Image = Config.Pics.atlas[c[1]]
		img.ImageRectOffset = Vector2.new(c[2], c[3])
		img.ImageRectSize = Vector2.new(CELL, CELL)
	else
		img.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId or 1) .. "&w=150&h=150"
		img.BackgroundTransparency = 0
		img.BackgroundColor3 = plain or Color3.fromRGB(205, 225, 240)
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(1, 0)
		cr.Parent = img
	end
	img.Parent = parent
	return img
end

function Art.ready(): boolean
	return Config.Art.gen ~= "rbxassetid://0"
end

-- one atlas cell as an ImageLabel that fills its parent
function Art.cell(parent: Instance, key: string, color: Color3?, z: number?): ImageLabel?
	local c = Config.Art.cells[key]
	if not c or not Art.ready() then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.Name = key
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = atlas(c[1])
	img.ImageRectOffset = Vector2.new(c[2], c[3])
	img.ImageRectSize = Vector2.new(CELL, CELL)
	img.ImageColor3 = color or WHITE
	img.ScaleType = Enum.ScaleType.Fit
	if z then
		img.ZIndex = z
	end
	img.Parent = parent
	return img
end

-- picture of any general / unit / base. opts.tint = team colour for units and bases,
-- opts.locked = silhouette (not found yet). Returns a transparent frame filling the parent.
function Art.item(parent: Instance, id: string, opts: any?): Frame
	opts = opts or {}
	local holder = Instance.new("Frame")
	holder.Name = "Art_" .. id
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	if opts.z then
		holder.ZIndex = opts.z
	end
	holder.Parent = parent
	local it = Config.Item(id)
	if not Art.ready() or not it then -- fallback until the pictures are uploaded: coloured disc + initial
		local disc = Instance.new("Frame")
		disc.Size = UDim2.fromScale(0.7, 0.7)
		disc.SizeConstraint = Enum.SizeConstraint.RelativeYY
		disc.Position = UDim2.fromScale(0.5, 0.5)
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.BackgroundColor3 = if opts.locked
			then LOCKED
			else (if it and it.color then it.color else (opts.tint or Color3.fromRGB(224, 69, 69)))
		disc.Parent = holder
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(1, 0)
		cr.Parent = disc
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.7, 0.7)
		t.Position = UDim2.fromScale(0.5, 0.5)
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = WHITE
		t.Text = if opts.locked then "?" else string.sub(id, 1, 1)
		t.Parent = disc
		return holder
	end
	if opts.locked then
		Art.cell(holder, id .. "_sil", opts.silColor or LOCKED)
	elseif it.kind == "General" then
		Art.cell(holder, id)
	else
		Art.cell(holder, id)
		Art.cell(holder, id .. "_mask", opts.tint or Color3.fromRGB(224, 69, 69))
	end
	return holder
end

-- currency icon (coin / gem / token / card) of a given pixel size
function Art.currency(parent: Instance, kind: string, size: number, pos: UDim2?, anchor: Vector2?): GuiObject
	local f = Instance.new("Frame")
	f.Name = "Cur_" .. kind
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(size, size)
	f.Position = pos or UDim2.fromScale(0.5, 0.5)
	f.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	f.Parent = parent
	if not Art.cell(f, kind) then -- fallback: plain coloured disc
		f.BackgroundTransparency = 0
		f.BackgroundColor3 = if kind == "coin"
			then Color3.fromRGB(255, 201, 40)
			elseif kind == "gem" then Color3.fromRGB(40, 200, 240)
			elseif kind == "token" then Color3.fromRGB(155, 75, 224)
			else Color3.fromRGB(79, 143, 240)
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(if kind == "card" then 0.2 else 1, 0)
		cr.Parent = f
	end
	return f
end

-- decal texture for a unit's bullet shape ("dot" = the plain round dot, no decal)
function Art.shot(shot: string?): string?
	if not shot or shot == "dot" then
		return nil
	end
	local id = (Config.Art.shots :: any)[shot]
	if not id or id == "rbxassetid://0" then
		return nil
	end
	return id
end

-- small vector drawing of a bullet shape for card corners
function Art.shotIcon(parent: Instance, shot: string?, color: Color3, size: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(size, size)
	f.Parent = parent
	local tex = Art.shot(shot)
	for i, p in { Vector2.new(0.5, 0.27), Vector2.new(0.22, 0.73), Vector2.new(0.78, 0.73) } do
		local s
		if tex then
			s = Instance.new("ImageLabel")
			s.Image = tex
			s.ImageColor3 = color
			s.BackgroundTransparency = 1
		else
			s = Instance.new("Frame")
			s.BackgroundColor3 = color
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(1, 0)
			cr.Parent = s
		end
		s.Name = "s" .. i
		s.Size = UDim2.fromScale(0.42, 0.42)
		s.Position = UDim2.fromScale(p.X, p.Y)
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Parent = f
	end
	return f
end

return Art
