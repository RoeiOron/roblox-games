--!strict
-- Looks: every alien customization option (the lobby's Disguise Lab) and the rules for a valid look.
-- Shared so the client menu and the server (which validates and dresses the character) agree. Skin 1 =
-- "Crew color": each crew slot gets its own color four aliens (green, blue, purple, grey). The head is
-- the classic Roblox alien head, tinted to the skin color; the body is a plain Roblox body (arms =
-- skin, torso = polo, legs = pants).

local Looks = {}

export type Look = {
	v: number, -- look format: 2 = "No Mask" is mask 1 (older saves are shifted up by one)
	mask: number,
	head: number, -- head size multiplier
	skin: number, -- 1 = crew color
	glow: number,
	toes: number, -- unused since the plain body (kept so old saves stay valid)
	shirt: number,
	shorts: number,
	hat: number,
	paint: string, -- PaintSize^2 chars, "0" = bare paper, "1".."#PaintColors" = ink
}

export type Option = { name: string, color: Color3?, material: Enum.Material? }

-- crew slot colors (slot 1..4)
Looks.CrewColors = {
	{ name = "Lime", color = Color3.fromRGB(168, 200, 40) },
	{ name = "Blue", color = Color3.fromRGB(70, 112, 196) },
	{ name = "Purple", color = Color3.fromRGB(150, 62, 196) },
	{ name = "Grey", color = Color3.fromRGB(176, 172, 166) },
}

Looks.Skins = {
	{ name = "Crew Color" },
	{ name = "Lime", color = Color3.fromRGB(168, 200, 40) },
	{ name = "Green", color = Color3.fromRGB(96, 176, 70) },
	{ name = "Blue", color = Color3.fromRGB(70, 112, 196) },
	{ name = "Purple", color = Color3.fromRGB(150, 62, 196) },
	{ name = "Grey", color = Color3.fromRGB(176, 172, 166) },
	{ name = "Pink", color = Color3.fromRGB(236, 128, 180) },
	{ name = "Yellow", color = Color3.fromRGB(240, 210, 60) },
	{ name = "Orange", color = Color3.fromRGB(240, 140, 50) },
	{ name = "Teal", color = Color3.fromRGB(50, 180, 170) },
	{ name = "Red", color = Color3.fromRGB(200, 60, 60) },
	{ name = "Midnight", color = Color3.fromRGB(46, 44, 64) },
	{ name = "Metallic", color = Color3.fromRGB(190, 196, 204), material = Enum.Material.Metal },
} :: { Option }

Looks.Glows = {
	{ name = "Green", color = Color3.fromRGB(90, 255, 110) },
	{ name = "Cyan", color = Color3.fromRGB(80, 230, 255) },
	{ name = "Pink", color = Color3.fromRGB(255, 100, 220) },
	{ name = "Yellow", color = Color3.fromRGB(255, 230, 80) },
	{ name = "Purple", color = Color3.fromRGB(170, 100, 255) },
	{ name = "Red", color = Color3.fromRGB(255, 70, 70) },
	{ name = "White", color = Color3.fromRGB(255, 255, 255) },
} :: { Option }

Looks.Shirts = {
	{ name = "Red Polo", color = Color3.fromRGB(214, 70, 34) },
	{ name = "Blue Polo", color = Color3.fromRGB(50, 90, 180) },
	{ name = "Green Polo", color = Color3.fromRGB(60, 140, 70) },
	{ name = "Yellow Polo", color = Color3.fromRGB(230, 190, 50) },
	{ name = "Black Polo", color = Color3.fromRGB(36, 36, 40) },
	{ name = "White Polo", color = Color3.fromRGB(236, 236, 230) },
	{ name = "Pink Polo", color = Color3.fromRGB(230, 120, 170) },
} :: { Option }

Looks.Shorts = {
	{ name = "Denim", color = Color3.fromRGB(64, 70, 84) },
	{ name = "Khaki", color = Color3.fromRGB(176, 150, 106) },
	{ name = "Black", color = Color3.fromRGB(30, 30, 34) },
	{ name = "Brown", color = Color3.fromRGB(96, 66, 44) },
} :: { Option }

Looks.Hats =
	{ { name = "None" }, { name = "Cap" }, { name = "Hard Hat" }, { name = "Bunny Ears" }, { name = "Beanie" } } :: { Option }

Looks.ToeNames = { "1 Toe", "2 Toes", "3 Toes", "4 Toes" }

Looks.HeadMin, Looks.HeadMax = 0.8, 1.5

-- Face masks: paper faces drawn from simple shapes (x, y, w, h in 0..1 of the paper), then the old
-- prop disguises. All presets: players don't draw their own (Roblox content rules).
--   dot  = filled ink circle          ring = eye: white circle, ink outline, pupil
--   bar  = ink stroke (r = rotation)  oval = filled ink oval (open mouth)
--   arc  = smile (or frown if up)     text = written words
export type Shape =
	{ kind: string, x: number, y: number, w: number, h: number, r: number?, up: boolean?, text: string? }
export type Mask = {
	name: string,
	shapes: { Shape }?,
	prop: string?,
	paint: boolean?,
	none: boolean?,
	hall: string?,
	gate: string?,
	cost: number?,
}

local function s(kind: string, x: number, y: number, w: number, h: number, extra: { [string]: any }?): Shape
	local t: any = { kind = kind, x = x, y = y, w = w, h = h }
	for k, v in extra or {} do
		t[k] = v
	end
	return t
end

Looks.Masks = {
	{ name = "No Mask", none = true }, -- the bare alien face
	{
		name = "Friendly",
		shapes = {
			s("ring", 0.3, 0.38, 0.2, 0.17),
			s("ring", 0.7, 0.38, 0.2, 0.17),
			s("bar", 0.3, 0.24, 0.22, 0.03, { r = -6 }),
			s("bar", 0.7, 0.24, 0.22, 0.03, { r = 6 }),
			s("arc", 0.5, 0.66, 0.5, 0.2),
		},
	},
	{
		name = "Shocked",
		shapes = { s("ring", 0.3, 0.36, 0.24, 0.22), s("ring", 0.7, 0.36, 0.24, 0.22), s("oval", 0.5, 0.72, 0.18, 0.2) },
	},
	{
		name = "Smug",
		shapes = {
			s("dot", 0.3, 0.4, 0.09, 0.08),
			s("dot", 0.7, 0.4, 0.09, 0.08),
			s("bar", 0.3, 0.33, 0.22, 0.03, { r = 10 }),
			s("bar", 0.7, 0.33, 0.22, 0.03, { r = -10 }),
			s("bar", 0.56, 0.7, 0.34, 0.03, { r = -12 }),
		},
	},
	{
		name = "Toothy",
		shapes = {
			s("ring", 0.3, 0.36, 0.18, 0.16),
			s("ring", 0.7, 0.36, 0.18, 0.16),
			s("bar", 0.5, 0.66, 0.5, 0.03),
			s("bar", 0.5, 0.78, 0.46, 0.03),
			s("bar", 0.32, 0.72, 0.02, 0.12),
			s("bar", 0.44, 0.72, 0.02, 0.12),
			s("bar", 0.56, 0.72, 0.02, 0.12),
			s("bar", 0.68, 0.72, 0.02, 0.12),
		},
	},
	{
		name = "Sleepy",
		shapes = { s("arc", 0.3, 0.4, 0.2, 0.1), s("arc", 0.7, 0.4, 0.2, 0.1), s("oval", 0.5, 0.72, 0.08, 0.08) },
	},
	{
		name = "Grumpy",
		shapes = {
			s("dot", 0.32, 0.42, 0.08, 0.08),
			s("dot", 0.68, 0.42, 0.08, 0.08),
			s("bar", 0.32, 0.32, 0.24, 0.04, { r = 18 }),
			s("bar", 0.68, 0.32, 0.24, 0.04, { r = -18 }),
			s("arc", 0.5, 0.76, 0.36, 0.14, { up = true }),
		},
	},
	{
		name = "Big Smile",
		shapes = { s("dot", 0.32, 0.38, 0.1, 0.12), s("dot", 0.68, 0.38, 0.1, 0.12), s("arc", 0.5, 0.6, 0.64, 0.34) },
	},
	{
		name = "Totally Human",
		shapes = {
			s("text", 0.5, 0.3, 0.86, 0.2, { text = "TOTALLY" }),
			s("text", 0.5, 0.52, 0.86, 0.2, { text = "HUMAN" }),
			s("arc", 0.5, 0.74, 0.3, 0.12),
		},
	},
	{ name = "Glasses & Mustache", prop = "1" },
	{ name = "Wig & Shades", prop = "3" },
	{ name = "Box Head", prop = "4" },
	-- (mask 13 used to be "My Drawing", painted by the player; Roblox limits free drawing others can see to 16+,
	-- so masks are presets only. Old drawn masks load as "Wink".)
	{
		name = "Wink",
		shapes = { s("ring", 0.3, 0.38, 0.2, 0.17), s("arc", 0.7, 0.4, 0.2, 0.1), s("arc", 0.5, 0.66, 0.46, 0.18) },
	},
	{
		name = "Cool Shades",
		shapes = {
			s("oval", 0.3, 0.4, 0.3, 0.16),
			s("oval", 0.7, 0.4, 0.3, 0.16),
			s("bar", 0.5, 0.38, 0.2, 0.04),
			s("arc", 0.56, 0.7, 0.3, 0.1),
		},
	},
	{
		name = "Star Eyes",
		shapes = {
			s("text", 0.3, 0.38, 0.26, 0.26, { text = "★" }),
			s("text", 0.7, 0.38, 0.26, 0.26, { text = "★" }),
			s("oval", 0.5, 0.72, 0.22, 0.16),
		},
	},
	-- HALLOWEEN 2026: 3D masks built in server/events/halloween/HalloweenMasks. `gate` = how it
	-- unlocks (group = free for Oron Labs members, candy = bought with candy, robux = limited edition).
	-- Always appended: saves index by position.
	{ name = "Pumpkin Head", hall = "pumpkin", gate = "group" }, -- 16
	{ name = "Ghost", hall = "ghost", gate = "candy", cost = 15 },
	{ name = "Skeleton", hall = "skeleton", gate = "candy", cost = 30 },
	{ name = "Mummy", hall = "mummy", gate = "candy", cost = 50 },
	{ name = "Vampire", hall = "vampire", gate = "robux", cost = 149 },
	{ name = "Werewolf", hall = "werewolf", gate = "robux", cost = 149 },
	{ name = "Frankenstein", hall = "frankenstein", gate = "robux", cost = 149 },
	{ name = "Witch", hall = "witch", gate = "robux", cost = 149 },
	{ name = "Plague Doctor", hall = "plague", gate = "robux", cost = 149 },
	{ name = "Grim Reaper", hall = "reaper", gate = "robux", cost = 149 },
	{ name = "Devil", hall = "devil", gate = "robux", cost = 149 },
	{ name = "Creepy Clown", hall = "clown", gate = "robux", cost = 149 },
	-- more candy masks, appended: 28..31
	{ name = "Black Cat", hall = "blackcat", gate = "candy", cost = 40 },
	{ name = "Bat", hall = "bat", gate = "candy", cost = 60 },
	{ name = "Spider", hall = "spider", gate = "candy", cost = 80 },
	{ name = "Zombie", hall = "zombie", gate = "candy", cost = 120 },
} :: { Mask }

-- text for the lab's locked-item button of an event mask (nil = a normal mask)
function Looks.gateText(idx: number, candy: number): string?
	local m = Looks.Masks[idx]
	if not m or not m.gate then
		return nil
	end
	if m.gate == "group" then
		return "Join the Oron Labs group: FREE"
	elseif m.gate == "candy" then
		return string.format("%d candy (you have %d)", m.cost or 0, candy)
	end
	return string.format("%d R$ - limited", m.cost or 0)
end

-- painting grid (the lab's paint screen)
Looks.PaintSize = 16
Looks.PaintColors = {
	Color3.fromRGB(24, 22, 26), -- ink
	Color3.fromRGB(200, 40, 40),
	Color3.fromRGB(40, 90, 200),
	Color3.fromRGB(50, 160, 60),
	Color3.fromRGB(240, 200, 40),
	Color3.fromRGB(240, 130, 180),
	Color3.fromRGB(255, 255, 255),
}

-- Free items; every other face sticker (mask) and skin colour is a 35 R$ unlock (Looks + DisguiseLab).
-- Masks: No Mask, Friendly, Big Smile, Totally Human. Skins: Crew Color, Green, Blue, Red.
Looks.FreeMasks = { [1] = true, [2] = true, [8] = true, [9] = true }
Looks.FreeSkins = { [1] = true, [3] = true, [4] = true, [11] = true }

-- owned = { masks = { idx... }, skins = { idx... } } (server-kept; a client's copy is never trusted)
export type Owned = { masks: { number }, skins: { number } }

-- false = the shop isn't open yet (no Developer Product): every sticker and colour is free for everyone
Looks.ShopEnabled = false

function Looks.owns(owned: Owned?, kind: string, idx: number): boolean
	local gated = kind == "mask" and Looks.Masks[idx] ~= nil and Looks.Masks[idx].gate ~= nil
	if gated then
		-- event masks are never free for everyone, even while the normal shop is closed
		local list = owned and owned.masks
		return list ~= nil and table.find(list, idx) ~= nil
	end
	if not Looks.ShopEnabled then
		return true
	end
	if kind == "mask" and Looks.FreeMasks[idx] then
		return true
	elseif kind == "skin" and Looks.FreeSkins[idx] then
		return true
	end
	local list = owned and (if kind == "mask" then owned.masks elseif kind == "skin" then owned.skins else nil)
	return list ~= nil and table.find(list, idx) ~= nil
end

function Looks.sanitizeOwned(t: any): Owned
	local o: Owned = { masks = {}, skins = {} }
	if type(t) ~= "table" then
		return o
	end
	for _, pair in { { "masks", #Looks.Masks }, { "skins", #Looks.Skins } } do
		local src = t[pair[1]]
		if type(src) == "table" then
			for _, v in src do
				if
					type(v) == "number"
					and v == v
					and v >= 1
					and v <= pair[2]
					and v % 1 == 0
					and not table.find((o :: any)[pair[1]], v)
				then
					table.insert((o :: any)[pair[1]], v)
				end
			end
		end
	end
	return o
end

function Looks.blankPaint(): string
	return string.rep("0", Looks.PaintSize * Looks.PaintSize)
end

function Looks.default(): Look
	return {
		v = 2,
		mask = 2,
		head = 1,
		skin = 1,
		glow = 1,
		toes = 4,
		shirt = 1,
		shorts = 1,
		hat = 1,
		paint = Looks.blankPaint(),
	}
end

local function int(v: any, lo: number, hi: number, fallback: number): number
	if type(v) ~= "number" or v ~= v then
		return fallback
	end
	return math.clamp(math.floor(v), lo, hi)
end

-- any table -> a valid Look (unknown / out-of-range fields fall back to the defaults)
function Looks.sanitize(t: any): Look
	local d = Looks.default()
	if type(t) ~= "table" then
		return d
	end
	local head = if type(t.head) == "number" and t.head == t.head then t.head else 1
	local paint = d.paint -- painted masks are gone: always blank
	local mask = t.mask
	if t.v == nil and type(mask) == "number" then
		mask += 1 -- saved before "No Mask" was added as mask 1
	end
	return {
		v = 2,
		-- a mask is a must: the alien face never shows ("No Mask" = 1 becomes Friendly)
		mask = math.max(2, int(mask, 1, #Looks.Masks, d.mask)),
		head = math.floor(math.clamp(head, Looks.HeadMin, Looks.HeadMax) * 100 + 0.5) / 100,
		skin = int(t.skin, 1, #Looks.Skins, d.skin),
		glow = int(t.glow, 1, #Looks.Glows, d.glow),
		toes = int(t.toes, 1, 4, d.toes),
		shirt = int(t.shirt, 1, #Looks.Shirts, d.shirt),
		shorts = int(t.shorts, 1, #Looks.Shorts, d.shorts),
		hat = int(t.hat, 1, #Looks.Hats, d.hat),
		paint = paint,
	}
end

-- skin color + material for a look and crew slot
function Looks.skinOf(look: Look, slot: number): (Color3, Enum.Material)
	local opt = Looks.Skins[look.skin]
	if opt.color then
		return opt.color, opt.material or Enum.Material.SmoothPlastic
	end
	return Looks.CrewColors[(slot - 1) % #Looks.CrewColors + 1].color, Enum.Material.SmoothPlastic
end

-- draws a paper mask face (shapes or painted pixels) into a GUI container
function Looks.drawFace(container: GuiObject, look: Look)
	for _, c in container:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local INK = Looks.PaintColors[1]
	local m = Looks.Masks[look.mask]
	if m.paint then
		local n = Looks.PaintSize
		for i = 1, n * n do
			local v = tonumber(look.paint:sub(i, i)) or 0
			if v > 0 then
				local f = Instance.new("Frame")
				f.BorderSizePixel = 0
				f.BackgroundColor3 = Looks.PaintColors[v]
				f.Size = UDim2.fromScale(1 / n + 0.002, 1 / n + 0.002)
				f.Position = UDim2.fromScale(((i - 1) % n) / n, ((i - 1) // n) / n)
				f.Parent = container
			end
		end
		return
	end
	for _, sh in m.shapes or {} do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(sh.x, sh.y)
		f.Size = UDim2.fromScale(sh.w, sh.h)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = INK
		f.Rotation = sh.r or 0
		if sh.kind == "dot" or sh.kind == "oval" then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = f
		elseif sh.kind == "ring" then
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = f
			local st = Instance.new("UIStroke")
			st.Thickness = 3
			st.Color = INK
			st.Parent = f
			local pupil = Instance.new("Frame")
			pupil.AnchorPoint = Vector2.new(0.5, 0.5)
			pupil.Position = UDim2.fromScale(0.5, 0.55)
			pupil.Size = UDim2.fromScale(0.42, 0.48)
			pupil.BackgroundColor3 = INK
			pupil.BorderSizePixel = 0
			local pc = c:Clone()
			pc.Parent = pupil
			pupil.Parent = f
		elseif sh.kind == "arc" then
			-- a gentle curved line (a normal smile, or a frown if up): short ink strokes along a parabola,
			-- corners up and the middle down. (The old clipped half-ring looked like a wide square "U".)
			f:Destroy()
			local abs = container.AbsoluteSize
			local aspect = if abs.X > 0 and abs.Y > 0 then abs.Y / abs.X else 1 -- container height / width
			local SEG = 8
			local sign = if sh.up then -1 else 1
			local function pt(t: number): (number, number)
				return sh.x + t * sh.w / 2, sh.y + sign * (sh.h / 2) * (0.5 - t * t)
			end
			for k = 0, SEG - 1 do
				local x1, y1 = pt(-1 + 2 * k / SEG)
				local x2, y2 = pt(-1 + 2 * (k + 1) / SEG)
				local dx, dy = x2 - x1, (y2 - y1) * aspect -- in width units
				local seg = Instance.new("Frame")
				seg.AnchorPoint = Vector2.new(0.5, 0.5)
				seg.Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2)
				seg.Size = UDim2.fromScale(math.sqrt(dx * dx + dy * dy) + 0.012, 0.035)
				seg.Rotation = math.deg(math.atan2(dy, dx))
				seg.BorderSizePixel = 0
				seg.BackgroundColor3 = INK
				local sc = Instance.new("UICorner")
				sc.CornerRadius = UDim.new(1, 0)
				sc.Parent = seg
				seg.Parent = container
			end
			continue
		elseif sh.kind == "text" then
			f.BackgroundTransparency = 1
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(1, 1)
			l.BackgroundTransparency = 1
			l.Text = sh.text or ""
			l.TextScaled = true
			l.Font = Enum.Font.PermanentMarker
			l.TextColor3 = INK
			l.Parent = f
		end
		f.Parent = container
	end
end

return Looks
