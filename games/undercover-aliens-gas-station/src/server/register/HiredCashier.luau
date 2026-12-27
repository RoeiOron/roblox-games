--!strict
-- HiredCashier: the Robux "Hire a Cashier" game pass (Config.CashierPassId). From day Config.CashierFromDay on,
-- if anyone in the crew owns it, an alien co-worker stands behind the counter and works the register whenever
-- nobody else is (Register's auto mode). Before that, a "Hire a cashier" prompt on the counter offers the pass.
-- Pass id 0 = not set up yet: no prompt, and only Studio testing (Config.CashierStudioTest) can switch it on.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Util = require(script.Parent.Parent.util.Util)

local HiredCashier = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local owns: { [Player]: boolean } = {}
local npc: Model? = nil
local prompt: ProximityPrompt? = nil
local regPart: BasePart

local function checkOwner(plr: Player)
	if cfg.CashierStudioTest and RunService:IsStudio() and table.find(cfg.DevUserIds, plr.UserId) then
		owns[plr] = true
		return
	end
	if cfg.CashierPassId == 0 then
		return
	end
	local ok, has = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, cfg.CashierPassId)
	end)
	owns[plr] = ok and has == true
end

local function anyOwner(): boolean
	for p, has in owns do
		if has and p.Parent then
			return true
		end
	end
	return false
end

function HiredCashier.active(): boolean
	return state ~= nil and state.day >= cfg.CashierFromDay and anyOwner()
end

local function showNpc(on: boolean)
	if on and not npc then
		local tpl = ServerStorage:FindFirstChild("AlienDummy0") :: Model?
		if not tpl then
			return
		end
		local m = tpl:Clone()
		m.Name = "HiredCashier"
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			elseif d:IsA("LuaSourceContainer") then
				d:Destroy()
			end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayName = "Cashier"
		end
		-- behind the register (the cashier side is +X), facing the customers, feet on the floor
		local _, size = m:GetBoundingBox()
		local spot = regPart.Position + Vector3.new(2.5, 0, 0)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { regPart.Parent :: Instance }
		local hit = workspace:Raycast(spot + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
		local floorY = if hit then hit.Position.Y else spot.Y - 2
		local at = Vector3.new(spot.X, floorY + size.Y / 2, spot.Z)
		m:PivotTo(CFrame.lookAt(at, at - Vector3.new(1, 0, 0)))
		local tag = Util.billboard(
			m.PrimaryPart or (m:FindFirstChildWhichIsA("BasePart") :: BasePart),
			"Tag",
			UDim2.fromScale(4, 0.8),
			Vector3.new(0, 4, 0),
			50
		)
		tag.Text = "🧑‍💼 Hired Cashier"
		m.Parent = regPart.Parent
		npc = m
	elseif not on and npc then
		npc:Destroy()
		npc = nil
	end
end

local function refresh()
	showNpc(HiredCashier.active())
	if prompt then
		-- offered from the cashier day on, while nobody here owns it, and only once the pass exists
		prompt.Enabled = cfg.CashierPassId ~= 0 and state.day >= cfg.CashierFromDay and not anyOwner()
	end
end

function HiredCashier.init(c: any, s: any, n: (Player?, string, string?) -> (), register: any)
	cfg, state, notify = c, s, n
	regPart = (workspace:WaitForChild("Station") :: any).Counter.Register
	register.setAutoCashier(HiredCashier.active)

	local p = Util.prompt(regPart, "Hire a cashier (R$)", "Cashier", 0)
	p.Name = "HireCashierPrompt"
	p.UIOffset = Vector2.new(0, -60)
	p.Enabled = false
	p.Triggered:Connect(function(plr)
		if cfg.CashierPassId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(plr, cfg.CashierPassId)
		end
	end)
	prompt = p

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, bought)
		if bought and passId == cfg.CashierPassId then
			owns[plr] = true
			notify(
				nil,
				"🧑‍💼 " .. plr.DisplayName .. " hired a cashier! He works the register when nobody else does.",
				"upgrade"
			)
			refresh()
		end
	end)
	for _, plr in Players:GetPlayers() do
		task.spawn(checkOwner, plr)
	end
	Players.PlayerAdded:Connect(function(plr)
		checkOwner(plr)
		refresh()
	end)
	Players.PlayerRemoving:Connect(function(plr)
		owns[plr] = nil
		task.defer(refresh)
	end)
	task.spawn(function()
		while true do
			pcall(refresh)
			task.wait(2)
		end
	end)
end

return HiredCashier
