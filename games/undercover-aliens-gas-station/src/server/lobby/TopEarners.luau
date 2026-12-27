--!strict
-- TopEarners: the top 3 money-makers, standing on a podium in the lobby as their own Roblox avatars (no masks),
-- with their lifetime earnings above them. Read from the OrderedDataStore that Station writes on save
-- (Config.TopEarnersStore). Refreshed every few minutes; in Studio (no DataStores) it shows empty plinths.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil
end

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.settings) :: any

local REFRESH = 300 -- seconds
-- the podium: by the east wall, facing the spawn (spawn is at x=0, z=26)
local CENTER = Vector3.new(36, 500, 26)
local FACING = CFrame.lookAt(CENTER, Vector3.new(0, 500, 26)).Rotation
local SPOTS = { -- rank -> offset along the podium (right of centre is +X in its own space) and height
	{ x = 0, h = 3 },
	{ x = -6, h = 2 },
	{ x = 6, h = 1.2 },
}
local MEDAL = { Color3.fromRGB(240, 196, 60), Color3.fromRGB(196, 200, 210), Color3.fromRGB(200, 130, 70) }

local folder = Instance.new("Folder")
folder.Name = "TopEarners"
folder.Parent = workspace:FindFirstChild("Lobby") or workspace

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = folder
	return p
end

-- title over the podium
local sign = part({
	Name = "TopSign",
	Size = Vector3.new(20, 3, 0.4),
	CFrame = CFrame.new(CENTER + Vector3.new(0, 13, 0)) * FACING * CFrame.new(0, 0, 3),
	Color = Color3.fromRGB(25, 30, 40),
	Material = Enum.Material.SmoothPlastic,
})
do
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.fromRGB(122, 236, 84)
	l.Text = "💰 TOP MONEY-MAKERS"
	l.Parent = g
	g.Parent = sign
end

local plinths: { Part } = {}
local labels: { TextLabel } = {}
for rank, s in SPOTS do
	local at = CFrame.new(CENTER) * FACING * CFrame.new(s.x, s.h / 2, 0)
	local pl = part({
		Name = "Plinth" .. rank,
		Size = Vector3.new(5, s.h, 5),
		CFrame = at,
		Color = MEDAL[rank],
		Material = Enum.Material.SmoothPlastic,
	})
	plinths[rank] = pl
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(7, 2)
	bb.StudsOffset = Vector3.new(0, s.h / 2 + 7.5, 0)
	bb.MaxDistance = 90
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.RichText = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.3
	l.Text = "#" .. rank
	l.Parent = bb
	bb.Parent = pl
	labels[rank] = l
end

local shown: { [number]: number } = {} -- rank -> userId on the plinth

local function place(rank: number, userId: number, dollars: number)
	local pl = plinths[rank]
	local name = "?"
	pcall(function()
		name = Players:GetNameFromUserIdAsync(userId)
	end)
	labels[rank].Text = string.format(
		"#%d %s\n<font color='#7AEC54'>$%s</font>",
		rank,
		name,
		tostring(dollars):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	)
	if shown[rank] == userId then
		return
	end
	shown[rank] = userId
	local old = folder:FindFirstChild("Avatar" .. rank)
	if old then
		old:Destroy()
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromUserId(userId)
	end)
	if not ok or not model then
		return
	end
	model.Name = "Avatar" .. rank
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local _, size = model:GetBoundingBox()
	model:PivotTo(CFrame.new(pl.Position + Vector3.new(0, pl.Size.Y / 2 + size.Y / 2, 0)) * FACING)
	model.Parent = folder
end

local function refresh()
	local ok, pages = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.TopEarnersStore):GetSortedAsync(false, 3)
	end)
	if not ok or not pages then
		return
	end
	for rank, entry in (pages :: any):GetCurrentPage() do
		local uid = tonumber(entry.key)
		if uid and rank <= 3 then
			place(rank, uid, entry.value)
		end
	end
end

task.spawn(function()
	while true do
		pcall(refresh)
		task.wait(REFRESH)
	end
end)

return nil
