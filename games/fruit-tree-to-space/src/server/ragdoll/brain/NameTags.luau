--!strict
-- The name and mood above a dummy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local BrainState = require(script.Parent.BrainState)
local Faces = require(script.Parent.Faces)

local NameTags = {}

-- the name tag: "Dan" + how it feels
function NameTags.makeTag(d: Model)
	local head = d:FindFirstChild("Head") :: BasePart?
	local s = BrainState.st[d]
	if not (head and s) then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "BrainTag"
	g.Adornee = head
	g.Size = UDim2.fromOffset(170, 40)
	g.StudsOffset = Vector3.new(0, 2.1, 0)
	g.MaxDistance = 70
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.ResetOnSpawn = false
	local function label(name: string, y: number, h: number, size: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, h)
		l.Position = UDim2.fromOffset(0, y)
		l.FontFace = Config.FONT
		l.TextSize = size
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.35
		l.Parent = g
		return l
	end
	label("Name", 0, 22, 20, Color3.new(1, 1, 1)).Text = (BrainState.ICON[s.kind] or "") .. " " .. s.name
	label("Status", 21, 18, 15, Color3.fromRGB(150, 255, 150)).Text = "😊 Fine"
	g.Parent = head
end

function NameTags.mood(d: Model, m: string, secs: number)
	local s = BrainState.st[d]
	if s then
		s.mood, s.moodUntil = m, os.clock() + secs
		Faces.drawFace(d, m)
	end
end

local CHOP_NAME = { LLeg = "left leg", RLeg = "right leg", LArm = "left arm", RArm = "right arm" }
function NameTags.setStatus(d: Model)
	-- the face: a short mood first, else from the state
	do
		local s = BrainState.st[d]
		if s then
			local m
			if d:GetAttribute("Ragdolled") or d:GetAttribute("Dead") then
				m = "KO"
			elseif s.moodUntil and os.clock() < s.moodUntil then
				m = s.mood
			elseif s.fight then
				m = "Angry"
			elseif s.fleeUntil and os.clock() < s.fleeUntil then
				m = "Scared"
			else
				local _, v = BrainState.R.Hurt(d)
				m = v > 0.45 and "Hurt" or "Neutral"
			end
			Faces.drawFace(d, m or "Neutral")
		end
	end
	local head = d:FindFirstChild("Head")
	local g = head and head:FindFirstChild("BrainTag")
	local l = g and g:FindFirstChild("Status") :: TextLabel?
	local s = BrainState.st[d]
	if not (l and s) then
		return
	end
	local text, color
	local chopped = nil
	for k, n in CHOP_NAME do
		if d:GetAttribute("Chopped_" .. k) then
			chopped = chopped and "lost limbs" or ("no " .. n)
		end
	end
	if d:GetAttribute("Dead") then
		text, color = "💀 Dead", Color3.fromRGB(190, 190, 200)
	elseif d:GetAttribute("Ragdolled") then
		text, color = "😵 Knocked down", Color3.fromRGB(255, 120, 120)
	elseif chopped then
		text, color = "🪓 " .. chopped, Color3.fromRGB(255, 160, 120)
	elseif s.fight then
		text, color = "😠 Angry", Color3.fromRGB(255, 150, 80)
	elseif s.fleeUntil and os.clock() < s.fleeUntil then
		text, color = "😱 Scared", Color3.fromRGB(255, 230, 120)
	else
		local limb, v = BrainState.R.Hurt(d)
		if limb and v > 0.25 then
			text, color = "🤕 Bruised " .. (BrainState.LIMB_NAME[limb] or ""), Color3.fromRGB(215, 160, 255)
		else
			text, color = "😊 Fine", Color3.fromRGB(150, 255, 150)
		end
	end
	if l.Text ~= text then
		l.Text = text
		l.TextColor3 = color
	end
end

return NameTags
