--!strict
-- Loudspeaker: the prank gadget for trolling the humans AND your crew. Once bought (Alien Screen,
-- Config.Upgrades.Loudspeaker) every crew member has a "Loudspeaker" tool. Click: a silly BLAAAARP
-- goes off at your feet (everyone in the station hears it, pitched randomly so it never sounds the
-- same twice); every human within Config.LoudspeakerRange jumps out of their skin with a speech
-- bubble, every crewmate in range jumps too. It is annoying, so a blast that startles humans adds a
-- little suspicion. Server-side, with a cooldown. Uses only sounds the game already has (Config.Sfx),
-- so there is nothing new to load.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Parent.util.Util)

local Loudspeaker = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local addSuspicion: ((number) -> ())?
local lastBlast: { [Player]: number } = {}
local lastTold: { [Player]: number } = {}

local BUBBLES = {
	"😱 WHAT WAS THAT?!",
	"🙀 Who farted?!",
	"😳 Did you hear that?",
	"🫨 My ears!",
	"😵 AAAH!",
	"🤨 Was that the fridge?",
	"🫣 Not again...",
}

-- { Config.Sfx key, playback speed }
local NOISES: { { any } } = {
	{ "Honk", 0.55 },
	{ "Honk", 1 },
	{ "Honk", 1.8 },
	{ "Puke", 1.5 },
	{ "Puke", 0.7 },
	{ "Honk", 2.6 },
}

local function toolOf(plr: Player): Tool?
	local char = plr.Character
	local t = char and char:FindFirstChild("Loudspeaker")
	if t and t:IsA("Tool") then
		return t
	end
	local bp = plr:FindFirstChildOfClass("Backpack")
	local b = bp and bp:FindFirstChild("Loudspeaker")
	return if b and b:IsA("Tool") then b else nil
end

local function bubble(on: BasePart, text: string, seconds: number)
	local l = Util.billboard(on, "Blast", UDim2.fromScale(3, 1.3), Vector3.new(0, 3.8, 0), 70)
	l.Text = text
	task.delay(seconds, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

local function startle(model: Model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Jump = true
	end
end

local function blast(plr: Player)
	local t = os.clock()
	if t - (lastBlast[plr] or 0) < cfg.LoudspeakerCooldown then
		return
	end
	local root = Util.rootOf(plr)
	if not root then
		return
	end
	lastBlast[plr] = t

	-- the noise
	local pick = NOISES[math.random(#NOISES)]
	local id = (cfg.Sfx or {})[pick[1]]
	if id then
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Volume = 1
		s.PlaybackSpeed = pick[2]
		s.RollOffMaxDistance = 140
		s.Parent = root
		s:Play()
		task.delay(4, function()
			s:Destroy()
		end)
	end
	bubble(root, "📢 BLAAARP!", 1.4)

	-- the humans
	local startled = 0
	local folder = (Workspace:FindFirstChild("Station") :: any)
		and (Workspace.Station :: any):FindFirstChild("LiveCustomers")
	if folder then
		for _, m in (folder :: Instance):GetChildren() do
			local r = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and (r.Position - root.Position).Magnitude <= cfg.LoudspeakerRange then
				startle(m :: Model)
				bubble(r, BUBBLES[math.random(#BUBBLES)], 2.2)
				startled += 1
			end
		end
	end
	if startled > 0 and addSuspicion then
		(addSuspicion :: (number) -> ())(math.min(startled, 3) * cfg.LoudspeakerSuspicion)
	end

	-- the crew
	for _, other in Players:GetPlayers() do
		local orp = Util.rootOf(other)
		if other ~= plr and orp and (orp.Position - root.Position).Magnitude <= cfg.LoudspeakerRange then
			startle(other.Character :: Model)
			if t - (lastTold[other] or 0) > 3 then
				lastTold[other] = t
				notify(other, "📢 " .. plr.DisplayName .. " blasted you with the Loudspeaker!", "info")
			end
		end
	end
end

local function giveTool(plr: Player)
	local bp = plr:FindFirstChildOfClass("Backpack")
	if not bp then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "Loudspeaker"
	tool.ToolTip = "📢 Blast an annoying noise: startles humans and crewmates nearby"
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.Activated:Connect(function()
		blast(plr)
	end)
	tool.Parent = bp
end

function Loudspeaker.init(c: any, s: any, n: (Player?, string, string?) -> (), suspicion: ((number) -> ())?)
	cfg, state, notify, addSuspicion = c, s, n, suspicion
	task.spawn(function()
		while true do
			local owned = state:level("Loudspeaker") > 0
			for _, plr in Players:GetPlayers() do
				local t = toolOf(plr)
				if owned and not t and plr.Character then
					giveTool(plr)
				elseif not owned and t then
					t:Destroy()
				end
			end
			task.wait(1)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastBlast[p] = nil
		lastTold[p] = nil
	end)
end

-- Studio tests: blast as this player, ignoring the tool
Loudspeaker.blast = blast

return Loudspeaker
