--!strict
-- RaceDecor.Build rebuilds Workspace.FlightCourses.RACE1.Decor (run it again after
-- BuildCourse("RACE1")).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config: any = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local RaceDecor = {}

local WHITE = Color3.new(1, 1, 1)
local SEA = Color3.fromRGB(40, 120, 220)
local CHECK_A = Color3.fromRGB(25, 25, 30)
local ISLAND_TOPS = { Color3.fromRGB(120, 230, 200), Color3.fromRGB(255, 244, 214), Color3.fromRGB(150, 230, 120) }
local ISLAND_SIDES = { Color3.fromRGB(255, 150, 200), Color3.fromRGB(140, 200, 255), Color3.fromRGB(200, 160, 255) }

function RaceDecor.Build(): string
	local course = Config.Flight.Courses.RACE1
	local model = Workspace:FindFirstChild("FlightCourses") and Workspace.FlightCourses:FindFirstChild("RACE1")
	if not course or not model then
		return "no RACE1"
	end
	local old = model:FindFirstChild("Decor")
	if old then
		old:Destroy()
	end
	local decor = Instance.new("Model")
	decor.Name = "Decor"
	local O: CFrame = course.Origin
	local function CF(r: number, y: number, d: number): CFrame
		return O * CFrame.new(r, y, -d)
	end
	local rng = Random.new(2710)

	local strip = model:FindFirstChild("Water")
	if strip and strip:IsA("BasePart") then
		strip.Transparency = 1 -- the course's 360-wide water strip stays the crash surface; the sea below is the look
	end
	-- the sea: big tiles far below (the course's water strip stays the crash surface; these are the look)
	local seaY = (course.Water and course.Water.Y or -160) - 1.2
	for d = -400, 2400, 1000 do
		for r = -1500, 1500, 1000 do
			local p = K.Deco(
				decor,
				{
					Name = "Sea",
					Size = Vector3.new(1000, 2, 1000),
					CFrame = CF(r, seaY, d),
					Color = SEA,
					Material = Enum.Material.SmoothPlastic,
					CastShadow = false,
				}
			)
			p.Transparency = 0.05
		end
	end

	-- cloud banks: under the ring line (soft floor 60-90 below it) and drifting beside it
	local function cloud(cf: CFrame, scale: number)
		local n = rng:NextInteger(3, 5)
		for i = 1, n do
			local s = scale * rng:NextNumber(0.6, 1.1)
			K.RoundBox(
				decor,
				cf
					* CFrame.new(
						(i - n / 2) * scale * 0.55,
						rng:NextNumber(-2, 4),
						rng:NextNumber(-scale * 0.3, scale * 0.3)
					),
				Vector3.new(s, s * 0.45, s * 0.8),
				WHITE,
				2,
				"Cloud"
			)
		end
	end
	for d = -60, 1900, 70 do
		cloud(CF(rng:NextNumber(-140, 140), rng:NextNumber(-90, -60), d), rng:NextNumber(26, 40))
		for _, s in ipairs({ -1, 1 }) do
			if rng:NextNumber() < 0.55 then
				cloud(
					CF(s * rng:NextNumber(110, 260), rng:NextNumber(-30, 150), d + rng:NextNumber(-30, 30)),
					rng:NextNumber(18, 34)
				)
			end
		end
	end

	-- floating islands with a tree, both sides of the course (well away from the rings)
	for i = 1, 14 do
		local s = if i % 2 == 0 then 1 else -1
		local r = s * rng:NextNumber(120, 220)
		local d = 60 + i * 125 + rng:NextNumber(-30, 30)
		local y = rng:NextNumber(10, 110)
		local w = rng:NextNumber(26, 44)
		local side = ISLAND_SIDES[rng:NextInteger(1, #ISLAND_SIDES)]
		local top = ISLAND_TOPS[rng:NextInteger(1, #ISLAND_TOPS)]
		K.RoundBox(decor, CF(r, y - 4, d), Vector3.new(w, 8, w), top, 2, "IslandTop")
		K.RoundBox(decor, CF(r, y - 12, d), Vector3.new(w * 0.75, 10, w * 0.75), side, 2, "IslandBody")
		K.RoundBox(decor, CF(r, y - 20, d), Vector3.new(w * 0.4, 8, w * 0.4), side, 2, "IslandTip")
		K.Tree(decor, CF(r, y, d), { Scale = rng:NextNumber(1.1, 1.6), Seed = 300 + i })
	end

	-- checkered start banner over the launch line, and at the finish
	local function banner(d: number, y: number, width: number, text: string)
		local cells = 16
		local cw = width / cells
		for i = 0, cells - 1 do
			for j = 0, 1 do
				K.Deco(
					decor,
					{
						Name = "Check",
						Size = Vector3.new(cw, cw, 1),
						CFrame = CF(-width / 2 + cw * (i + 0.5), y + cw * (j + 0.5), d),
						Color = if (i + j) % 2 == 0 then CHECK_A else WHITE,
						CastShadow = false,
					}
				)
			end
		end
		for _, s in ipairs({ -1, 1 }) do
			K.Part(
				decor,
				{
					Name = "Pole",
					Size = Vector3.new(3, y + cw * 2 + 6, 3),
					CFrame = CF(s * (width / 2 + 1.5), (y + cw * 2 + 6) / 2 - 40, d),
					Color = WHITE,
				}
			)
		end
		local signAt = CF(0, y + cw * 2 + 6, d).Position
		K.Sign(
			decor,
			CFrame.lookAt(signAt, signAt - CF(0, 0, 0).LookVector),
			text,
			{ Width = 34, Height = 7, Posts = false, Lift = 0 }
		)
	end
	banner(30, 64, 64, "🏁 FIZZ GRAND PRIX")

	decor.Parent = model
	return "ok"
end

return RaceDecor
