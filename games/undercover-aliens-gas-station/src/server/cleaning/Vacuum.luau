--!strict
-- Vacuum: the Robux "Trash Vacuum" game pass (Config.VacuumPassId). Owners get a Vacuum in their hotbar:
--   click anywhere          sucks up every piece of trash within Config.VacuumRange (no bag limit)
--   click at the analyzer   empties it into the analyzer (same Alien Points per piece as by hand)
-- The count shows on the tool's name ("Vacuum (12)"). A "Get the Vacuum" prompt on the analyzer offers the pass.
-- Pass id 0 = not set up: only Studio testing (Config.VacuumStudioTest) switches it on.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Util = require(script.Parent.Parent.util.Util)

local Vacuum = {}

local cfg: any
local notify: (Player?, string, string?) -> ()
local Mess: any
local Alien: any
local owns: { [Player]: boolean } = {}
local held: { [Player]: number } = {} -- pieces inside each player's vacuum
local last: { [Player]: number } = {}

local function checkOwner(plr: Player)
	if cfg.VacuumStudioTest and RunService:IsStudio() and table.find(cfg.DevUserIds, plr.UserId) then
		owns[plr] = true
		return
	end
	if cfg.VacuumPassId == 0 then
		return
	end
	local ok, has = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, cfg.VacuumPassId)
	end)
	owns[plr] = ok and has == true
end

local function toolOf(plr: Player): Tool?
	for _, where in { plr.Character, plr:FindFirstChildOfClass("Backpack") } :: { Instance? } do
		if where then
			for _, t in where:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("Vacuum") then
					return t
				end
			end
		end
	end
	return nil
end

local function label(plr: Player)
	local t = toolOf(plr)
	if t then
		local n = held[plr] or 0
		t.Name = if n > 0 then string.format("Vacuum (%d)", n) else "Vacuum"
	end
end

local function use(plr: Player)
	local t = os.clock()
	if t - (last[plr] or 0) < cfg.VacuumCooldown then
		return
	end
	last[plr] = t
	-- the vacuum's whoosh (Handle.Suck, a short slice of the running sound)
	local tool = toolOf(plr)
	local h = tool and tool:FindFirstChild("Handle")
	local snd = h and h:FindFirstChild("Suck") :: Sound?
	if snd then
		snd.TimePosition = snd.PlaybackRegion.Min
		snd:Play()
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	-- at the analyzer: empty it
	local an = Alien.analyzerPos()
	if an and (held[plr] or 0) > 0 and (an - root.Position).Magnitude < 9 then
		local put = Alien.depositPieces(plr, held[plr])
		held[plr] -= put
		label(plr)
		return
	end
	local n = Mess.vacuum(plr, root.Position, cfg.VacuumRange)
	if n > 0 then
		held[plr] = (held[plr] or 0) + n
		notify(
			plr,
			string.format(
				"🌀 Vacuumed %d piece%s (%d inside) — empty it at the analyzer",
				n,
				if n == 1 then "" else "s",
				held[plr]
			),
			"info"
		)
		label(plr)
	else
		notify(plr, "🌀 No trash nearby", "info")
	end
end

local function give(plr: Player)
	local bp = plr:FindFirstChildOfClass("Backpack")
	if not bp then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "Vacuum"
	tool:SetAttribute("Vacuum", true)
	tool.ToolTip = "🌀 Suck up all the trash around you"
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	-- the red upright cleaner (ServerStorage.VacuumTemplate: Handle = the grip, the rest welded to it)
	local tpl = game:GetService("ServerStorage"):FindFirstChild("VacuumTemplate")
	if tpl then
		local copy = tpl:Clone() -- clone as one so the welds keep pointing at the copied Handle
		for _, p in copy:GetChildren() do
			p.Parent = tool
		end
		copy:Destroy()
		tool.Grip = cfg.VacuumGrip or CFrame.new()
	else
		tool.RequiresHandle = false
	end
	tool.Activated:Connect(function()
		use(plr)
	end)
	tool.Parent = bp
	label(plr)
end

function Vacuum.init(c: any, n: (Player?, string, string?) -> (), mess: any, alien: any)
	cfg, notify, Mess, Alien = c, n, mess, alien
	-- the offer: a display vacuum hanging on the wall behind the analyzer (Config.VacuumDisplay = its grip
	-- CFrame); its prompt only shows right next to it so it never steals E from the analyzer
	local offer: ProximityPrompt? = nil
	local tpl = game:GetService("ServerStorage"):FindFirstChild("VacuumTemplate")
	local rooms = (workspace:WaitForChild("Station") :: any).Rooms
	if tpl and cfg.VacuumPassId ~= 0 then
		local old = rooms:FindFirstChild("VacuumDisplay")
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = "VacuumDisplay"
		local copy = tpl:Clone()
		for _, p in copy:GetChildren() do
			p.Parent = m
		end
		copy:Destroy()
		local handle = m:FindFirstChild("Handle") :: BasePart
		m.PrimaryPart = handle
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanQuery = true
			elseif p:IsA("Sound") or p:IsA("WeldConstraint") then
				p:Destroy()
			end
		end
		local at = cfg.VacuumDisplay or (CFrame.new(-32.6, 7.2, -62.32) * CFrame.Angles(0, math.pi, 0))
		m:PivotTo(at)
		-- the wall hook it hangs on
		local hook = Instance.new("Part")
		hook.Name = "Hook"
		hook.Anchored = true
		hook.Size = Vector3.new(0.5, 0.3, 0.6)
		hook.Color = Color3.fromRGB(120, 122, 128)
		hook.Material = Enum.Material.Metal
		hook.CFrame = at * CFrame.new(0, -0.95, -0.15)
		hook.Parent = m
		m.Parent = rooms
		local p = Util.prompt(m:FindFirstChild("Bag") :: BasePart, "Get the Trash Vacuum (R$)", "Vacuum", 0)
		p.Name = "VacuumOffer"
		p.MaxActivationDistance = 4.5
		p:SetAttribute("HideWhen", "Trash")
		p.Triggered:Connect(function(plr)
			MarketplaceService:PromptGamePassPurchase(plr, cfg.VacuumPassId)
		end)
		offer = p
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, bought)
		if bought and passId == cfg.VacuumPassId then
			owns[plr] = true
			notify(nil, "🌀 " .. plr.DisplayName .. " got the Trash Vacuum!", "upgrade")
		end
	end)
	for _, plr in Players:GetPlayers() do
		task.spawn(checkOwner, plr)
	end
	Players.PlayerAdded:Connect(checkOwner)
	Players.PlayerRemoving:Connect(function(plr)
		owns[plr], held[plr], last[plr] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			for _, plr in Players:GetPlayers() do
				if owns[plr] and plr.Character and not toolOf(plr) then
					give(plr)
				end
			end
			local _ = offer
			task.wait(1)
		end
	end)
end

-- trash pieces inside every vacuum (the trash quest's stuck check in Tutorial)
function Vacuum.heldTotal(): number
	local n = 0
	for _, v in held do
		n += v
	end
	return n
end

return Vacuum
