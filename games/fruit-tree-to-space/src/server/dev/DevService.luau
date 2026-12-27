--!strict
--[[
	DevService — testing tools that never work for normal players.

	MONEY PAD: a green pad outside every plot's entrance. Step on it -> enough coins for
	your NEXT tree upgrade (at least $10K), so testing big numbers stays fast.
	It only exists in Studio, or in live servers when Config.DevUserIds has ids,
	and it only pays in Studio or to those UserIds (checked on the SERVER).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local DevService = {}

local PAD_AMOUNT = 10000
local COOLDOWN = 1.0

local function isDev(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	return table.find(Config.DevUserIds, player.UserId) ~= nil
end

local function makePad(cf: CFrame, parent: Instance)
	local pad = Instance.new("Part")
	pad.Name = "DevMoneyPad"
	pad.Anchored = true
	pad.Size = Vector3.new(9, 1, 9)
	pad.CFrame = cf
	pad.Color = Color3.fromRGB(70, 230, 90)
	pad.Material = Enum.Material.Neon
	pad.Parent = parent

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 50)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Config.FONT
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(190, 255, 120)
	label.TextStrokeTransparency = 0
	label.Text = "💰 +Next upgrade (DEV)"
	label.Parent = gui
	gui.Parent = pad

	local last: { [Player]: number } = {}
	pad.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player or not isDev(player) then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < COOLDOWN then
			return
		end
		last[player] = now
		local tier = math.max(1, DataService.Get(player, "TreeTier"))
		local level = DataService.Get(player, "TreeLevel")
		local nextCost = level < Config.MaxLevel and Config.GrowCost(tier, level) or Config.EvolveCost(tier)
		DataService.Add(player, "Coins", math.max(PAD_AMOUNT, nextCost))
	end)
end

function DevService.Start()
	-- Set Config.DevPads = true to bring them back.
	if not Config.DevPads then
		return
	end
	if not RunService:IsStudio() and #Config.DevUserIds == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "DevPads"
	folder.Parent = workspace
	for i = 1, Config.MaxPlots do
		local a = (i - 1) / Config.MaxPlots * math.pi * 2
		local center = Vector3.new(math.cos(a), 0, math.sin(a)) * Config.PlotRingRadius
		local F = CFrame.lookAt(center, Vector3.zero)
		-- just outside the front wall, to the right of the entrance
		local pos = (F * CFrame.new(22, 0.5, -Config.PlotSize / 2 - 9)).Position
		makePad(CFrame.new(pos), folder)
	end
end

return DevService
