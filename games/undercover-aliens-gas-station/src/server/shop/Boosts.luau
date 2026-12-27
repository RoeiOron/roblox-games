--!strict
-- Boosts: the Robux offers on the Alien Screen (Config: DoubleCashPassId, DoubleApPassId, PackProductId).
--   * 2x Money / 2x Alien Points game passes: if ANY player in this station owns one, the station's earnings of
--     that kind are doubled for everybody (StationState.cashMult / apMult). Workspace attributes BoostCash /
--     BoostAP tell the clients; each player gets OwnsBoostCash / OwnsBoostAP for their own buttons.
--   * Saucer Repair Kit (developer product): Config.PackCash + Config.PackAP into the station you're in.
--     Granted once per PurchaseId (kept in the station save: state.receipts) and saved right away.
-- Client -> server: remote "BoostShop" { buy = "cash" | "ap" | "pack" } opens the Roblox purchase prompt.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LookService = require(script.Parent.Parent.crew.Looks)

local Boosts = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local save: () -> ()
local owns: { [Player]: { cash: boolean, ap: boolean } } = {}

local function passOwned(plr: Player, id: number): boolean
	if not id or id == 0 then
		return false
	end
	local ok, has = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, id)
	end)
	return ok and has == true
end

local function refresh()
	local cash, ap = false, false
	for p, o in owns do
		if p.Parent then
			cash = cash or o.cash
			ap = ap or o.ap
		end
	end
	if state then
		state.cashMult = if cash then 2 else 1
		state.apMult = if ap then 2 else 1
	end
	workspace:SetAttribute("BoostCash", cash)
	workspace:SetAttribute("BoostAP", ap)
end

local function check(plr: Player)
	owns[plr] = { cash = passOwned(plr, cfg.DoubleCashPassId), ap = passOwned(plr, cfg.DoubleApPassId) }
	plr:SetAttribute("OwnsBoostCash", owns[plr].cash)
	plr:SetAttribute("OwnsBoostAP", owns[plr].ap)
	refresh()
end

function Boosts.init(c: any, s: any, n: (Player?, string, string?) -> (), saveFn: () -> ())
	cfg, state, notify, save = c, s, n, saveFn
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:FindFirstChild("BoostShop") :: RemoteEvent?
	if not remote then
		local r = Instance.new("RemoteEvent")
		r.Name = "BoostShop"
		r.Parent = remotes
		remote = r
	end
	local last: { [Player]: number } = {}
	(remote :: RemoteEvent).OnServerEvent:Connect(function(plr: Player, msg: any)
		if type(msg) ~= "table" or os.clock() - (last[plr] or 0) < 1 then
			return
		end
		last[plr] = os.clock()
		if msg.buy == "cash" and not (owns[plr] and owns[plr].cash) then
			MarketplaceService:PromptGamePassPurchase(plr, cfg.DoubleCashPassId)
		elseif msg.buy == "ap" and not (owns[plr] and owns[plr].ap) then
			MarketplaceService:PromptGamePassPurchase(plr, cfg.DoubleApPassId)
		elseif msg.buy == "pack" then
			MarketplaceService:PromptProductPurchase(plr, cfg.PackProductId)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, bought)
		if not bought or not owns[plr] then
			return
		end
		if passId == cfg.DoubleCashPassId then
			owns[plr].cash = true
			plr:SetAttribute("OwnsBoostCash", true)
			notify(nil, "💰 " .. plr.DisplayName .. " got 2x MONEY — the whole crew earns double!", "upgrade")
		elseif passId == cfg.DoubleApPassId then
			owns[plr].ap = true
			plr:SetAttribute("OwnsBoostAP", true)
			notify(
				nil,
				"👽 " .. plr.DisplayName .. " got 2x ALIEN POINTS — the whole crew earns double!",
				"upgrade"
			)
		end
		refresh()
	end)
	-- the Saucer Repair Kit
	LookService.onReceipt(cfg.PackProductId, function(info: any): Enum.ProductPurchaseDecision
		local plr = Players:GetPlayerByUserId(info.PlayerId)
		if not plr or not state then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		state.receipts = state.receipts or {}
		local id = tostring(info.PurchaseId)
		if table.find(state.receipts, id) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		table.insert(state.receipts, id)
		while #state.receipts > 40 do
			table.remove(state.receipts, 1)
		end
		state.cash += cfg.PackCash
		state.ap += cfg.PackAP
		state.dirty = true
		notify(
			nil,
			string.format(
				"🛠 %s bought a Saucer Repair Kit: +%s and +%d 👽 for the station!",
				plr.DisplayName,
				cfg.fmt(cfg.PackCash),
				cfg.PackAP
			),
			"upgrade"
		)
		task.spawn(save)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(check, p)
	end
	Players.PlayerAdded:Connect(check)
	Players.PlayerRemoving:Connect(function(p)
		owns[p], last[p] = nil, nil
		refresh()
	end)
end

return Boosts
