--!strict
-- Lobby doors + world start platforms
--   DoorSign_i  (attr Door, World)   "1 · WORLD 1  1/3" = levels of that world you've finished
--   StartSign_i (attr Course, Level) "2 · SANDSTONE CANYON  ⏱ 0:11.2 " (best time + medal) or "  " while locked
--   Lock_i      (attr Course)         the cage on a locked level's pad disappears (locally) once the level it needs is cleared
--   A billboard over each start pad: "Recommended: 2L Bottle · Feather Wings" + ✅ ready / weaker + your best %
--   (gear is only RECOMMENDED: weaker gear may start and will come up short; Formulas.RecommendedGear(course)).
--   PortalSign (attr PortalSign = Level = n, Course) PORTAL LINE: the sign over portal n in the lobby:
--   "▶ NAME" (open)
--                "NAME ⏱ 0:11.2 " (cleared), "CLEAR LEVEL m" (locked) or "COMING SOON" (the next level is not built yet), the gear
--                billboard over its pad while it is open, and a local "⬇ NEXT" over the lowest open portal you have not cleared.
-- The server still refuses a locked level (FlightService.begin -> FlightState{Locked}).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local F = Config.Flight
local T = F.Tunnels

local TunnelLobbyController = { Priority = 63 }

local doorSigns: { Instance } = {}
local startSigns: { Instance } = {}
local portalSigns: { Instance } = {}
local nextMarker: BillboardGui? = nil
local locks: { Instance } = {}
local advice: { [Instance]: { gui: BillboardGui, gear: TextLabel, status: TextLabel } } = {} -- start sign -> billboard over its pad

local function formatTime(seconds: number): string
	local m = math.floor(seconds / 60)
	return string.format("%d:%04.1f", m, seconds - m * 60)
end

local function medalOf(course: any, seconds: number): string
	local m = course.Medals
	if seconds <= m.Gold then
		return "🥇"
	elseif seconds <= m.Silver then
		return "🥈"
	elseif seconds <= m.Bronze then
		return "🥉"
	end
	return ""
end

local function shortName(course: any): string
	return string.upper(string.match(course.Name, "· (.+)$") or course.Name)
end

local function setText(sign: Instance, text: string)
	local label = sign:FindFirstChildWhichIsA("TextLabel", true)
	if label then
		label.Text = text
	end
end

local function scan()
	table.clear(doorSigns)
	table.clear(startSigns)
	table.clear(portalSigns)
	table.clear(locks)
	local root = Workspace:FindFirstChild("FlightCourses")
	if not root then
		return
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Model") then
			if d:GetAttribute("PortalSign") ~= nil then
				table.insert(portalSigns, d)
			elseif d:GetAttribute("Door") ~= nil then
				table.insert(doorSigns, d)
			elseif d:GetAttribute("Level") ~= nil then
				table.insert(startSigns, d)
			elseif string.sub(d.Name, 1, 5) == "Lock_" and d:GetAttribute("Course") ~= nil then
				table.insert(locks, d)
			end
		end
	end
end

-- the recommended-gear billboard over a start platform's pad (made once per sign, local only)
local function adviceFor(sign: Instance): any
	local existing = advice[sign]
	if existing and existing.gui.Parent then
		return existing
	end
	local platform = sign.Parent
	local pad = platform and platform:FindFirstChild("Pad_" .. tostring(sign:GetAttribute("Level"))) -- (a portal's sign + pad share its model)
	if not (pad and pad:IsA("BasePart")) then
		return nil
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "GearAdvice"
	gui.Size = UDim2.fromOffset(300, 64)
	gui.StudsOffset = Vector3.new(0, 9, 0)
	gui.MaxDistance = 260
	gui.LightInfluence = 0
	local function line(name: string, y: number, h: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, h)
		l.Position = UDim2.fromOffset(0, y)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.2
		l.Parent = gui
		return l
	end
	local entry = { gui = gui, gear = line("Gear", 0, 34), status = line("Status", 36, 26) }
	gui.Parent = pad
	advice[sign] = entry
	return entry
end

local function refresh()
	local data = StateController.GetValue("flight")
	local best = if type(data) == "table" and type(data.best) == "table" then data.best else {}
	local function unlocked(course: any): boolean
		return course.Requires == nil or best[course.Requires] ~= nil
	end
	for _, sign in ipairs(doorSigns) do
		local door = sign:GetAttribute("Door")
		local worldId = sign:GetAttribute("World")
		local world = type(worldId) == "string" and F.Worlds[worldId] or nil
		if world then
			local done = 0
			for _, id in ipairs(world.Levels) do
				if best[id] ~= nil then
					done += 1
				end
			end
			setText(
				sign,
				`{UiKit.Fill(T.Ui.World, { n = tostring(door), name = world.Name })}  {UiKit.Fill(
					T.Ui.Stars,
					{ done = tostring(done), total = tostring(#world.Levels) }
				)}`
			)
		end
	end
	for _, sign in ipairs(startSigns) do
		local courseId = sign:GetAttribute("Course")
		local course = type(courseId) == "string" and F.Courses[courseId] or nil
		if course then
			local text = `{sign:GetAttribute("Level")} · {shortName(course)}`
			local mine = tonumber(best[courseId])
			if mine then
				text ..= "  " .. UiKit.Fill(T.Ui.Best, { time = formatTime(mine), medal = medalOf(course, mine) })
			elseif not unlocked(course) then
				text ..= "  " .. T.Ui.Lock
			end
			setText(sign, text)
			-- recommended gear
			local entry = if course.NeedGear then adviceFor(sign) else nil
			if entry then
				local recLevel, recWings = Formulas.RecommendedGear(course)
				entry.gear.Text = UiKit.Fill(F.Ui.RecommendSign, {
					bottle = UiKit.Fill(F.Ui.FuelNeed, { level = tostring(recLevel) }), -- the fuel comes from the Fizz level
					wings = (F.Wings[recWings] or {}).Name or "?",
				})
				local myFuel = Formulas.FuelFor(
					tonumber(StateController.GetValue("fizz")) or 0,
					tonumber(StateController.GetValue("rebirths")) or 0
				)
				local myWings = if type(data) == "table" then tonumber(data.wings) or 1 else 1
				local bottleOk, wingsOk = Formulas.GearMeets(course, myFuel, myWings) -- by stats (event gear has mid-tier stats)
				local ready = bottleOk and wingsOk
				local status = if ready then F.Ui.RecommendOk else F.Ui.RecommendLow
				local pct = if type(data) == "table" and type(data.bestPct) == "table"
					then tonumber(data.bestPct[courseId])
					else nil
				if pct and not mine then
					status ..= "  ·  " .. UiKit.Fill(F.Ui.BestPct, { pct = tostring(pct) })
				end
				entry.status.Text = status
				entry.status.TextColor3 = if ready then Color3.fromRGB(140, 255, 150) else Color3.fromRGB(255, 200, 90)
			end
		end
	end
	-- PORTAL LINE signs
	local PLU: any = F.PortalLine and F.PortalLine.Ui
	local nextPortal: Instance? = nil
	local nextN = math.huge
	if PLU then
		local levels = F.PortalLine.Levels
		local lastBuilt = levels[#levels]
		for _, sign in ipairs(portalSigns) do
			local n = tonumber(sign:GetAttribute("PortalSign")) or 0
			local courseId = sign:GetAttribute("Course")
			local course = if type(courseId) == "string" and courseId ~= "" then F.Courses[courseId] else nil
			local text: string
			local open = false
			if course then
				local name = shortName(course)
				local mine = tonumber(best[courseId])
				open = unlocked(course)
				if mine then
					text = UiKit.Fill(PLU.Best, { name = name, time = formatTime(mine), medal = medalOf(course, mine) })
				elseif open then
					text = UiKit.Fill(PLU.Open, { name = name })
					if n < nextN then
						nextN = n
						nextPortal = sign.Parent
					end
				else
					text = UiKit.Fill(PLU.Locked, { m = tostring(PortalLayout.NumberOf(course.Requires) or (n - 1)) })
				end
				local entry = if course.NeedGear then adviceFor(sign) else nil
				if entry then
					-- only over the levels you have not cleared yet (a row of them floated in the middle of the screen)
					local show = open and mine == nil
					entry.gui.Enabled = show
					entry.gui.MaxDistance = F.PortalLine.GearDistance
					if show then
						local recLevel, recWings = Formulas.RecommendedGear(course)
						entry.gear.Text = UiKit.Fill(F.Ui.RecommendSign, {
							bottle = UiKit.Fill(F.Ui.FuelNeed, { level = tostring(recLevel) }), -- fuel = Fizz level
							wings = (F.Wings[recWings] or {}).Name or "?",
						})
						local myFuel = Formulas.FuelFor(
							tonumber(StateController.GetValue("fizz")) or 0,
							tonumber(StateController.GetValue("rebirths")) or 0
						)
						local myWings = if type(data) == "table" then tonumber(data.wings) or 1 else 1
						local bottleOk, wingsOk = Formulas.GearMeets(course, myFuel, myWings)
						local ready = bottleOk and wingsOk
						entry.status.Text = if ready then F.Ui.RecommendOk else F.Ui.RecommendLow
						entry.status.TextColor3 = if ready
							then Color3.fromRGB(140, 255, 150)
							else Color3.fromRGB(255, 200, 90)
					end
				end
			elseif n == #levels + 1 and best[lastBuilt] ~= nil then
				text = PLU.Soon
			else
				text = UiKit.Fill(PLU.Locked, { m = tostring(n - 1) })
			end
			setText(sign, text)
		end
		-- the NEXT marker over the lowest open portal you have not cleared yet (local only)
		local plate = nextPortal and nextPortal:FindFirstChild("Plate")
		if plate and plate:IsA("BasePart") then
			local marker = nextMarker
			if not marker then
				local gui = Instance.new("BillboardGui")
				gui.Name = "NextPortal"
				gui.Size = UDim2.fromOffset(170, 56)
				gui.StudsOffset = Vector3.new(0, 7, 0)
				gui.MaxDistance = 2000
				gui.LightInfluence = 0
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.Size = UDim2.fromScale(1, 1)
				l.Font = Enum.Font.FredokaOne
				l.TextScaled = true
				l.Text = PLU.Next
				l.TextColor3 = Color3.fromRGB(255, 220, 70)
				local st = Instance.new("UIStroke")
				st.Thickness = 3
				st.Color = Color3.fromRGB(28, 22, 40)
				st.Parent = l
				l.Parent = gui
				marker = gui
				nextMarker = gui
			end
			(marker :: BillboardGui).Parent = plate
		elseif nextMarker then
			nextMarker.Parent = nil
		end
	end
	for _, lock in ipairs(locks) do
		local courseId = lock:GetAttribute("Course")
		local course = type(courseId) == "string" and F.Courses[courseId] or nil
		if course then
			local open = unlocked(course)
			for _, p in ipairs(lock:GetDescendants()) do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = if open then 1 else 0
					p.CanCollide = not open -- local only: your own character can walk / land through
				end
			end
		end
	end
end

function TunnelLobbyController:Start()
	task.spawn(function()
		Workspace:WaitForChild("FlightCourses", 30)
		task.wait(1)
		scan()
		refresh()
	end)
	StateController.Observe("flight", function()
		refresh()
	end)
	StateController.Observe("equippedBottle", function()
		refresh()
	end)
end

return TunnelLobbyController
