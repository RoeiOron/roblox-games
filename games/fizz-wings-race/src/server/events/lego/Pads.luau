--!strict
-- Signs and pads.

export type SignOpts = {
	Width: number?,
	Height: number?,
	Color: Color3?,
	Frame: Color3?,
	TextColor: Color3?,
	Posts: boolean?,
	Lift: number?,
}

export type PadOpts = { Radius: number?, Color: Color3?, Rim: Color3?, Glow: boolean? }

local Bricks = require(script.Parent.Bricks)

local Pads = {}

-- A wooden board with a darker frame plank, FredokaOne text with the Ink stroke, optional posts.
-- The text faces the CFrame's LookVector. Board bottom sits at Lift (default 4 with posts, 0 without).
function Pads.Sign(parent: Instance, at: Vector3 | CFrame, text: string, opts: SignOpts?): Model
	local o: SignOpts = opts or {}
	local w = o.Width or 16
	local h = o.Height or 6
	local posts = o.Posts ~= false
	local lift = o.Lift or (if posts then 4 else 0)
	local cf = Bricks.toCF(at)
	local model = Bricks.newModel(nil, "Sign")
	local boardCF = cf * CFrame.new(0, lift + h / 2 + 1, 0)
	Bricks.Part(
		model,
		{
			Name = "Frame",
			Size = Vector3.new(w + 2, h + 2, 1),
			CFrame = boardCF * CFrame.new(0, 0, 0.5),
			Color = o.Frame or Bricks.P.WoodDark,
		}
	)
	local board = Bricks.Part(
		model,
		{
			Name = "Board",
			Size = Vector3.new(w, h, 1),
			CFrame = boardCF * CFrame.new(0, 0, -0.3),
			Color = o.Color or Bricks.P.Wood,
		}
	)
	if posts then
		for s = -1, 1, 2 do
			Bricks.Part(
				model,
				{
					Name = "Post",
					Size = Vector3.new(1.4, lift + 1, 1.4),
					CFrame = cf * CFrame.new(s * (w / 2 - 1.5), (lift + 1) / 2, 1.2),
					Color = Bricks.P.WoodDark,
				}
			)
		end
	end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 24
	sg.LightInfluence = 0
	sg.MaxDistance = 400
	sg.Parent = board
	Bricks.label(sg, text, o.TextColor or Bricks.P.Cream, 5)
	model.Parent = parent
	return model
end

-- The pixel-rounded pad from the upgrade rows: a white stepped rim with a colored stepped top
function Pads.Pad(parent: Instance, at: Vector3 | CFrame, opts: PadOpts?): Model
	local o: PadOpts = opts or {}
	local r = o.Radius or 8
	local c = o.Color or Bricks.rgb(90, 230, 90)
	local cf = Bricks.toCF(at)
	local model = Bricks.newModel(nil, "Pad")
	local function octo(rad: number, y: number, h: number, color: Color3, mat: Enum.Material?)
		local d = rad * 2
		for _, sz in ipairs({
			Vector3.new(d, h, d * 0.6),
			Vector3.new(d * 0.6, h, d),
			Vector3.new(d * 0.84, h, d * 0.84),
		}) do
			Bricks.Part(
				model,
				{
					Name = "Pad",
					Size = Vector3.new(Bricks.snap(sz.X), h, Bricks.snap(sz.Z)),
					CFrame = cf * CFrame.new(0, y, 0),
					Color = color,
					Material = mat or Bricks.Material,
				}
			)
		end
	end
	octo(r + 1.5, 0.5, 1, o.Rim or Bricks.P.Cream)
	octo(r, 1.1, 1.2, c, if o.Glow then Enum.Material.Neon else nil)
	model.Parent = parent
	return model
end

return Pads
