--!strict
-- Util: small helpers shared by the server systems (parts, prompts, labels, remotes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Util = {}

function Util.part(props: { [string]: any }, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	if parent then
		p.Parent = parent
	end
	return p
end

function Util.prompt(
	parent: Instance,
	action: string,
	object: string,
	hold: number?,
	key: Enum.KeyCode?
): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = 8
	p.RequiresLineOfSight = false
	if key then
		p.KeyboardKeyCode = key
	end
	p.Parent = parent
	return p
end

function Util.billboard(parent: Instance, name: string, size: UDim2, offset: Vector3, maxDist: number?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = size
	gui.StudsOffset = offset
	gui.MaxDistance = maxDist or 60
	gui.AlwaysOnTop = false
	local bg = Instance.new("Frame")
	bg.Name = "Bubble"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.BackgroundTransparency = 0.05
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.3, 0)
	c.Parent = bg
	bg.Parent = gui
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.Size = UDim2.fromScale(0.92, 0.9)
	l.Position = UDim2.fromScale(0.04, 0.05)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.fromRGB(30, 30, 30)
	l.Parent = bg
	gui.Parent = parent
	return l
end

-- set the text of a SurfaceGui made by the map builder (Label/Text)
function Util.setSurfaceText(part: Instance, text: string, color: Color3?)
	local g = part:FindFirstChild("Label")
	local t = g and g:FindFirstChild("Text") :: TextLabel?
	if t then
		t.Text = text
		if color then
			t.TextColor3 = color
		end
	end
end

local remotesFolder: Folder? = nil
function Util.remote(name: string): RemoteEvent
	if not remotesFolder then
		local f = ReplicatedStorage:FindFirstChild("Remotes") :: Folder?
		if not f then
			f = Instance.new("Folder")
			f.Name = "Remotes"
			f.Parent = ReplicatedStorage
		end
		remotesFolder = f
	end
	local folder = remotesFolder :: Folder
	local r = folder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	return r :: RemoteEvent
end

-- per-player rate limiter: returns true if the call should be dropped
function Util.limiter(gap: number): (Player) -> boolean
	local last: { [Player]: number } = {}
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	return function(p: Player): boolean
		local t = os.clock()
		if t - (last[p] or 0) < gap then
			return true
		end
		last[p] = t
		return false
	end
end

-- small chores (binning boxes / trash, picking up litter, scrubbing goo and the toilet) pay a tiny tidy bonus;
-- Station installs the handler (it owns the cash and the daily cap)
local tidyFn: ((Player) -> ())? = nil
function Util.onTidy(fn: (Player) -> ())
	tidyFn = fn
end
function Util.tidy(plr: Player)
	if tidyFn then
		tidyFn(plr)
	end
end

function Util.rootOf(plr: Player): BasePart?
	local c = plr.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Util.near(plr: Player, pos: Vector3, dist: number): boolean
	local r = Util.rootOf(plr)
	return r ~= nil and (r.Position - pos).Magnitude <= dist
end

return Util
