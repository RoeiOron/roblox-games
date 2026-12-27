--!strict
-- PromptFocus: you use the thing you're LOOKING at. Roblox on its own picks prompts by distance, and pump /
-- register prompts were AlwaysShow, so with trash next to a pump the trash's "Pick up" kept the focus (and E
-- grabbed it) while you were looking at the nozzle.
-- Every few frames: of the prompts in range, per key (E, R, F...) only the one closest to the centre of your
-- view (plus a little for distance) stays usable; the others get MaxActivationDistance 0 on this client only.
-- The server's own range is remembered per prompt (servers never change it after creating a prompt).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end

local player = Players.LocalPlayer

local range: { [ProximityPrompt]: number } = {} -- the server's MaxActivationDistance
local written: { [ProximityPrompt]: number } = {} -- what this script last set

local function track(p: ProximityPrompt)
	if range[p] then
		return
	end
	range[p] = p.MaxActivationDistance
	-- everything goes through our pick, so Roblox's own "one per key" choice can't override it
	p.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	-- with a keyboard the prompt is pressed with its key, so its bubble mustn't grab the mouse (a clickable
	-- bubble under the cursor ate the right-drag / first-person look and the view "stuck" on it). Phones tap it.
	if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		p.ClickablePrompt = false
	end
	p:GetPropertyChangedSignal("MaxActivationDistance"):Connect(function()
		if written[p] ~= p.MaxActivationDistance then
			range[p] = p.MaxActivationDistance -- changed by the server
		end
	end)
	p.AncestryChanged:Connect(function()
		if not p:IsDescendantOf(Workspace) then
			range[p] = nil
			written[p] = nil
		end
	end)
end

for _, d in Workspace:GetDescendants() do
	if d:IsA("ProximityPrompt") then
		track(d)
	end
end
Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		track(d)
	end
end)

local function where(p: ProximityPrompt): Vector3?
	local par = p.Parent
	if par and par:IsA("Attachment") then
		return par.WorldPosition
	elseif par and par:IsA("BasePart") then
		return par.Position
	elseif par and par:IsA("Model") then
		return par:GetPivot().Position
	end
	return nil
end

local function set(p: ProximityPrompt, dist: number)
	if p.MaxActivationDistance ~= dist then
		written[p] = dist
		p.MaxActivationDistance = dist
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.08 then
		return
	end
	acc = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = Workspace.CurrentCamera
	if not root or not cam then
		return
	end
	local camPos, look = cam.CFrame.Position, cam.CFrame.LookVector
	-- first person: only what's under the centre dot; third person: roughly where the camera faces
	local head = char:FindFirstChild("Head") :: BasePart?
	local firstPerson = head ~= nil and (camPos - head.Position).Magnitude < 1.6
	local cone = if firstPerson then 22 else 60
	local best: { [Enum.KeyCode]: ProximityPrompt } = {}
	local bestScore: { [Enum.KeyCode]: number } = {}
	-- almost everything is on E, so prompts can depend on what's in your hands:
	--   attribute Needs = "Box"/"Can"/"Trash"...  only offered while holding that
	--   attribute HideWhen = "Box"/...            not offered while holding that
	local carry = player:GetAttribute("CarryKind")
	local holdingKind = if type(carry) == "string" then carry else ""
	for p, maxd in range do
		local pos = where(p)
		if not pos or not p.Enabled then
			continue
		end
		local needs = p:GetAttribute("Needs")
		if type(needs) == "string" and needs ~= holdingKind then
			continue
		end
		if p:GetAttribute("HideWhen") == holdingKind and holdingKind ~= "" then
			continue
		end
		local d = (pos - root.Position).Magnitude
		if d > maxd then
			continue
		end
		local to = pos - camPos
		local angle = if to.Magnitude > 0.01 then math.deg(math.acos(math.clamp(to.Unit:Dot(look), -1, 1))) else 0
		local limit = if d < 3 then cone * 1.6 else cone -- right up close, a bit wider
		if angle > limit then
			continue -- not looking at it
		end
		local score = angle + d * 1.5
		if type(needs) == "string" then
			score -= 40 -- made for what you're holding (pour the can, stock the box, bin the trash): it wins
		end
		local key = p.KeyboardKeyCode
		if not bestScore[key] or score < bestScore[key] then
			best[key], bestScore[key] = p, score
		end
	end
	for p, maxd in range do
		set(p, if best[p.KeyboardKeyCode] == p then maxd else 0)
	end
	-- the Drop script uses this: E drops what you hold only when no E prompt is in view
	player:SetAttribute("EPromptInView", best[Enum.KeyCode.E] ~= nil)
end)

-- Shelf spots: each spot has an invisible click zone (click with a box in your hands to put a product there).
-- Without a box those zones only turned the cursor into a hand all over the shelves, on top of the products
-- and price tags, so on this client they're switched off unless you're holding a box.
local spotRange: { [ClickDetector]: number } = {}
local spotWritten: { [ClickDetector]: number } = {}

local function holdingBox(): boolean
	return player:GetAttribute("CarryKind") == "Box"
end

local function applySpot(cd: ClickDetector)
	local want = if holdingBox() then spotRange[cd] or 0 else 0
	if cd.MaxActivationDistance ~= want then
		spotWritten[cd] = want
		cd.MaxActivationDistance = want
	end
end

local function trackSpot(cd: Instance)
	if not cd:IsA("ClickDetector") then
		return
	end
	local zone = cd.Parent
	if not zone or not zone.Name:match("^Spot%d") then
		return
	end
	if spotRange[cd] then
		return
	end
	spotRange[cd] = cd.MaxActivationDistance
	cd:GetPropertyChangedSignal("MaxActivationDistance"):Connect(function()
		if spotWritten[cd] ~= cd.MaxActivationDistance then
			spotRange[cd] = cd.MaxActivationDistance -- the server opened / closed the store
			applySpot(cd)
		end
	end)
	cd.AncestryChanged:Connect(function()
		if not cd:IsDescendantOf(Workspace) then
			spotRange[cd] = nil
			spotWritten[cd] = nil
		end
	end)
	applySpot(cd)
end

for _, d in Workspace:GetDescendants() do
	trackSpot(d)
end
Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ClickDetector") then
		task.defer(trackSpot, d)
	end
end)
player:GetAttributeChangedSignal("CarryKind"):Connect(function()
	for cd in spotRange do
		applySpot(cd)
	end
end)

return nil
