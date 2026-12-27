--!strict
-- Prankster: a social chase. From day 2, once per open day, a cheeky kid in a red hoodie walks in,
-- grabs something off a shelf, yells YOINK and runs for the road. The whole crew can chase him: press
-- E next to him (Tackle) to catch him. The catcher gets a bounty (cash + Alien Points, crew rank XP
-- too), the snack goes back on the shelf. If he reaches the road he gets away with it (a little
-- reputation lost). He stops now and then to taunt, so anyone who runs after him can catch him.
-- Custom events: PranksterCaught / PranksterEscaped.

local PathfindingService = game:GetService("PathfindingService")

local Util = require(script.Parent.Parent.util.Util)
local Weirdos = require(script.Parent.Parent.customers.Appearances)
local Funnel = require(script.Parent.Parent.analytics.Funnel)

local Prankster = {}

local FROM_DAY = 2
local BOUNTY_CASH = 2500 -- cents
local BOUNTY_AP = 20
local RUN_SPEED = 15 -- a little slower than a crew member (16), and he stops to taunt
local TAUNTS = { "😜 YOINK!", "😜 Too slow!", "🤪 Catch me, weirdo!", "😝 Nyeh nyeh!", "🏃 Bye bye snacks!" }

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local deps: any
local station: any
local folder: Folder
local rng = Random.new()
local comeAt: number? = nil
local running = false
local current: Model? = nil

local function say(root: BasePart, text: string, secs: number?)
	local old = root:FindFirstChild("PranksterSay")
	if old then
		old:Destroy()
	end
	local l = Util.billboard(root, "PranksterSay", UDim2.fromScale(7, 1.6), Vector3.new(0, 6.4, 0), 90)
	l.Text = text
	task.delay(secs or 2.5, function()
		local g = l.Parent and l.Parent.Parent
		if g and g.Parent then
			g:Destroy()
		end
	end)
end

-- the avatar loader re-applies the description's skin colours once the rig is in the world: paint again after
local function repaint(model: Model, colors: { [string]: Color3 })
	local hum = model:FindFirstChildOfClass("Humanoid")
	local desc = hum and hum:FindFirstChildOfClass("HumanoidDescription")
	if desc then
		desc:Destroy()
	end
	for _ = 1, 3 do
		for n, c in colors do
			local p = model:FindFirstChild(n)
			if p and p:IsA("BasePart") then
				p.Color = c
				if p:IsA("MeshPart") and n == "Head" then
					p.TextureID = ""
				end
			end
		end
		task.wait(0.3)
	end
end

local function dress(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("Shirt") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") then
			d:Destroy()
		end
	end
	for _, n in { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" } do
		local p = model:FindFirstChild(n) :: BasePart?
		if p then
			p.Color = Color3.fromRGB(215, 45, 45) -- red hoodie
		end
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	if head then
		local tag = Util.billboard(head, "PranksterTag", UDim2.fromScale(6, 1), Vector3.new(0, 2.6, 0), 120)
		tag.Text = "🦹 SNACK THIEF"
		tag.TextColor3 = Color3.fromRGB(255, 110, 90)
	end
end

local function step(hum: Humanoid, pos: Vector3, timeout: number): boolean
	local finished, reached = false, false
	local conn = hum.MoveToFinished:Connect(function(r)
		finished, reached = true, r
	end)
	hum:MoveTo(pos)
	local t0 = os.clock()
	while not finished and os.clock() - t0 < timeout and hum.Parent and hum:GetAttribute("Caught") ~= true do
		task.wait(0.1)
	end
	conn:Disconnect()
	return reached
end

local function walkTo(hum: Humanoid, root: BasePart, pos: Vector3)
	local path =
		PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
	local ok = pcall(function()
		path:ComputeAsync(root.Position, pos)
	end)
	if ok and path.Status == Enum.PathStatus.Success then
		local wps = path:GetWaypoints()
		for i = 2, #wps do
			if not hum.Parent or hum:GetAttribute("Caught") then
				return
			end
			if not step(hum, wps[i].Position, 5) then
				break
			end
		end
	else
		step(hum, pos, 10)
	end
end

local function run()
	running = true
	local ok, err = pcall(function()
		local mk = station.Markers
		local model = Weirdos.make(rng)
		model.Name = "SnackThief"
		dress(model)
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		hum.WalkSpeed = 11
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		model:PivotTo(CFrame.new(mk.CustomerSpawn.Position + Vector3.new(0, 3, 0)))
		model.Parent = folder
		root:SetNetworkOwner(nil)
		Weirdos.animate(model)
		local red = Color3.fromRGB(215, 45, 45)
		task.spawn(
			repaint,
			model,
			{
				UpperTorso = red,
				LowerTorso = red,
				LeftUpperArm = red,
				RightUpperArm = red,
				LeftLowerArm = red,
				RightLowerArm = red,
			}
		)
		current = model
		walkTo(hum, root, mk.DoorOutside.Position)
		walkTo(hum, root, mk.DoorInside.Position)
		local k = deps.Store.pickShelf(rng)
		if not k or state.phase ~= "Day" then
			say(root, "🙄 Nothing to steal here…", 3)
			task.wait(2)
			walkTo(hum, root, mk.DoorOutside.Position)
			walkTo(hum, root, mk.CustomerSpawn.Position)
			return
		end
		walkTo(hum, root, deps.Store.shelfSpot(k))
		local loot = deps.Store.takeFrom(k)
		if not loot then
			return
		end
		local name = (cfg.Products[loot] or {}).name or "a snack"
		say(root, TAUNTS[1], 2.5)
		notify(
			nil,
			string.format("🦹 A SNACK THIEF grabbed %s and is running for it! CATCH HIM (E)!", name),
			"upgrade"
		)
		-- now he can be caught
		local prompt = Util.prompt(root, "Tackle", "Snack thief", 0)
		prompt.MaxActivationDistance = 11
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		local caughtBy: Player? = nil
		prompt.Triggered:Connect(function(plr)
			if caughtBy or hum:GetAttribute("Caught") then
				return
			end
			caughtBy = plr
			hum:SetAttribute("Caught", true)
		end)
		hum.WalkSpeed = RUN_SPEED
		local escape = mk.CustomerSpawn.Position:Lerp(mk.CarExit.Position, 0.35)
		local legs = { mk.DoorInside.Position, mk.DoorOutside.Position, mk.CustomerSpawn.Position, escape }
		for _, at in legs do
			if hum:GetAttribute("Caught") then
				break
			end
			walkTo(hum, root, at)
			-- a cheeky pause: the crew's chance
			if not hum:GetAttribute("Caught") and at ~= escape then
				say(root, TAUNTS[rng:NextInteger(2, #TAUNTS)], 1.8)
				local t0 = os.clock()
				while os.clock() - t0 < 1.4 and not hum:GetAttribute("Caught") do
					task.wait(0.1)
				end
			end
		end
		prompt:Destroy()
		if hum:GetAttribute("Caught") and caughtBy then
			local plr = caughtBy :: Player
			hum.WalkSpeed = 0
			hum.PlatformStand = true
			root.AssemblyLinearVelocity = Vector3.new(0, 30, 0) + root.CFrame.LookVector * -10 -- tackled!
			say(root, "😵 Okay okay, I give up!", 3)
			deps.Store.putBack(loot)
			state.cash += BOUNTY_CASH
			state:addAp(BOUNTY_AP)
			state.dirty = true
			notify(
				nil,
				string.format("🏆 %s caught the snack thief! %s is back on the shelf.", plr.DisplayName, name),
				"win"
			)
			notify(plr, string.format("+%s bounty and +%d %s", cfg.fmt(BOUNTY_CASH), BOUNTY_AP, cfg.PointsName), "ok")
			pcall(function()
				deps.CrewProgress.credit(plr, BOUNTY_CASH)
			end)
			Funnel.event(plr, "PranksterCaught", 1)
			task.wait(3)
			hum.PlatformStand = false
			hum.WalkSpeed = 12
			walkTo(hum, root, mk.CustomerSpawn.Position)
		else
			say(root, "😜 Hehehe, bye!", 2.5)
			state:addRep(-2)
			notify(
				nil,
				string.format("😜 The snack thief got away with %s! Next time, chase him down (E).", name),
				"warn"
			)
			Funnel.event(deps.owner(), "PranksterEscaped", 1)
		end
	end)
	if not ok then
		warn("[Prankster] run failed:", err)
	end
	if current then
		current:Destroy()
		current = nil
	end
	running = false
end

function Prankster.onStartDay()
	comeAt = nil
	if state.day >= FROM_DAY then
		-- somewhere between 25% and 70% of the day
		comeAt = os.clock() + cfg.DayLength * rng:NextNumber(0.25, 0.7)
	end
end

function Prankster.onEndDay()
	comeAt = nil
	if current then
		current:Destroy()
		current = nil
	end
end

function Prankster.tick(_dt: number)
	if comeAt and not running and os.clock() >= comeAt and state.phase == "Day" then
		comeAt = nil
		task.spawn(run)
	end
end

function Prankster.debugRun()
	if not running then
		task.spawn(run)
	end
end

function Prankster.init(c: any, s: any, n: (Player?, string, string?) -> (), d: any)
	cfg, state, notify, deps = c, s, n, d
	station = workspace:WaitForChild("Station")
	folder = Instance.new("Folder")
	folder.Name = "LivePrankster"
	folder.Parent = station
end

return Prankster
