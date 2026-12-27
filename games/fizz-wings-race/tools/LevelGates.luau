--!strict
-- End gates: the end of every world level (Config.Flight.Courses with a World) becomes TWO Lego gates side by side
-- across course.Finish (Formulas.EndGates): LEFT green "+N TROPHIES · FREE", RIGHT gold "3x TROPHIES · R$84".
-- Flying through either clears the level (FlightController / FlightService); the gold one also prompts the WinsTriple product.
-- The old finish (Gates.Finish band, the "LEVEL N CLEAR!" sign, Level 9's hula hoop) is removed. Everything here is
-- decoration: no collision, no query (a flyer never bonks on a gate).
-- Run (Command Bar, Edit): require(script.Parent.LevelGates).Build()   (safe to re-run; CaveBuilder.BuildWorld
-- rebuilds the levels without the gates, so run this after it)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local EG: any = F.EndGates
local LevelGates = {}

local WHITE = Color3.fromRGB(255, 255, 255)

-- one gate: Lego pillars + a beam, a neon inner frame, a see-through glowing curtain and a sign on top facing the flyer
local function gate(
	parent: Instance,
	name: string,
	path: any,
	g: any,
	color: Color3,
	text: string,
	sub: string,
	pillar: number
)
	local m = Instance.new("Model")
	m.Name = name
	local frame = path:CF(g.R, g.Y + g.Height / 2, g.D) -- centre of the opening, looking down the course
	local w, h = g.Width - pillar, g.Height
	local dark = K.Shade(color, -0.25)
	for s = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Pillar",
				Size = Vector3.new(pillar, h + 4, 4),
				CFrame = frame * CFrame.new(s * (w / 2 + pillar / 2), 0, 0),
				Color = dark,
			}
		)
		K.Deco(
			m,
			{
				Name = "Trim",
				Size = Vector3.new(1, h, 1.2),
				CFrame = frame * CFrame.new(s * (w / 2 - 0.5), 0, -1.2),
				Color = color,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	K.Deco(
		m,
		{
			Name = "Beam",
			Size = Vector3.new(w + pillar * 2, 4, 4),
			CFrame = frame * CFrame.new(0, h / 2 + 2, 0),
			Color = dark,
		}
	)
	K.Deco(
		m,
		{
			Name = "Trim",
			Size = Vector3.new(w, 1, 1.2),
			CFrame = frame * CFrame.new(0, h / 2 - 0.5, -1.2),
			Color = color,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	local curtain = K.Deco(
		m,
		{
			Name = "Curtain",
			Size = Vector3.new(w, h, 0.4),
			CFrame = frame,
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 0.82,
			CastShadow = false,
		}
	)
	-- the words are written ON the curtain (its Back face looks up the course at the flyer): in the tunnel levels the gate
	-- fills the tunnel, so a sign above the beam would sit inside the rock, and a sign inside the opening would be a wall
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Words"
	sg.Face = Enum.NormalId.Back
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 16
	sg.LightInfluence = 0
	sg.MaxDistance = 600
	sg.Parent = curtain
	local function words(t: string, y: number, height: number, width: number)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = K.Font
		l.TextScaled = true
		l.Text = t
		l.TextColor3 = WHITE
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.fromScale(0.5, y)
		l.Size = UDim2.fromScale(width, height)
		local st = Instance.new("UIStroke")
		st.Thickness = 6
		st.Color = K.Palette.Ink
		st.Parent = l
		l.Parent = sg
	end
	words(text, 0.1, 0.2, 0.92)
	words(sub, 0.32, 0.12, 0.5)
	m.Parent = parent
	return m
end

function LevelGates.Build(): number
	local root = Workspace:FindFirstChild("FlightCourses")
	if not root then
		warn("[LevelGates] Workspace.FlightCourses not found")
		return 0
	end
	local built, parts = 0, 0
	for courseId, course in pairs(F.Courses) do
		local left, right = Formulas.EndGates(course)
		local level = root:FindFirstChild(courseId)
		if not (left and right and level) then
			continue
		end
		-- the old single finish
		local gates = level:FindFirstChild("Gates")
		local oldFinish = gates and gates:FindFirstChild("Finish")
		if oldFinish then
			oldFinish:Destroy()
		end
		for _, child in ipairs(level:GetChildren()) do
			if child.Name == "Sign" then
				local label = child:FindFirstChildWhichIsA("TextLabel", true)
				if label and string.find(label.Text, "CLEAR!", 1, true) then
					child:Destroy()
				end
			end
		end
		local hoop = level:FindFirstChild("Hoop", true)
		if hoop and hoop.Parent and hoop.Parent.Name == "Toys" then
			hoop:Destroy()
		end
		local old = level:FindFirstChild("EndGates")
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = "EndGates"
		local path = FlightPath.For(course)
		local pillar = EG.Divider
		local wins = course.Wins or F.Rewards.FinishWins
		local freeText = (string.gsub(EG.Free.Text, "{wins}", tostring(wins)))
		gate(m, "FreeGate", path, left, EG.Free.Color, freeText, EG.Free.Sub, pillar)
		gate(m, "TripleGate", path, right, EG.Triple.Color, EG.Triple.Text, EG.Triple.Sub, pillar)
		m.Parent = level
		built += 1
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
	end
	print(`[LevelGates] {built} levels got end gates ({parts} parts)`)
	return built
end

return LevelGates
