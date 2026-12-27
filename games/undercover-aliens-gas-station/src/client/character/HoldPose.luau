--!strict
-- HoldPose: hands out in front while you're holding something. The server turns the shoulders forward
-- (Carry.holdArms rotates the shoulder attachments), but the alien idle / walk animations rotate the arms back
-- down through the joints' Transform. So after the animations run each frame, every client clears the shoulder
-- and elbow Transforms of every crew member who's holding something (animations play on each client, so each
-- client has to do it for everyone it sees).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end

local JOINTS = {
	{ "RightUpperArm", "RightShoulder" },
	{ "LeftUpperArm", "LeftShoulder" },
	{ "RightLowerArm", "RightElbow" },
	{ "LeftLowerArm", "LeftElbow" },
}

local function holding(p: Player): boolean
	local kind = p:GetAttribute("CarryKind")
	return type(kind) == "string" and kind ~= "" and kind ~= "Nozzle"
end

RunService.Stepped:Connect(function()
	for _, p in Players:GetPlayers() do
		local char = p.Character
		if not char or not holding(p) then
			continue
		end
		for _, j in JOINTS do
			local part = char:FindFirstChild(j[1])
			local joint = part and part:FindFirstChild(j[2])
			if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
				(joint :: any).Transform = CFrame.identity
			end
		end
	end
end)

return nil
