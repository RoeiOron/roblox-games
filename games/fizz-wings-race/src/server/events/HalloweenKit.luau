--!strict
-- Builds the Halloween decorations when the event starts and clears them after it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local KitBasics = require(script.Parent.halloween.KitBasics)
local Places = require(script.Parent.halloween.Places)

require(script.Parent.halloween.HalloweenProps)
require(script.Parent.halloween.EventStands)

local HalloweenKit = {}

-- API
function HalloweenKit.Clear()
	for i = #KitBasics.undo, 1, -1 do
		pcall(KitBasics.undo[i])
	end
	table.clear(KitBasics.undo)
	table.clear(KitBasics.board)
	if KitBasics.root then
		KitBasics.root:Destroy()
		KitBasics.root = nil
	end
	local folder = Workspace:FindFirstChild("Event")
	local old = folder and folder:FindFirstChild("Halloween")
	if old then
		old:Destroy()
	end
end

function HalloweenKit.PartCount(): number
	local n = 0
	if KitBasics.root then
		for _, d in ipairs(KitBasics.root:GetDescendants()) do
			if d:IsA("BasePart") then
				n += 1
			end
		end
	end
	return n
end

function HalloweenKit.SetBoard(title: string?, line: string?, sub: string?)
	local values = { Title = title, Line = line, Sub = sub }
	for key, label in pairs(KitBasics.board) do
		local v = values[key]
		if v and label.Parent then
			label.Text = v
		end
	end
end

function HalloweenKit.Build(event: any): (Folder, { [string]: Vector3 })
	HalloweenKit.Clear()
	local D = event.Decor
	KitBasics.lightsLeft = D.Lights
	local folder = Workspace:FindFirstChild("Event")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Event"
		folder.Parent = Workspace
	end
	local r = Instance.new("Folder")
	r.Name = "Halloween"
	KitBasics.root = r
	-- hunt spots first (their rays must not hit the new decoration); then the areas
	local hunt = Places.buildHunt(r, event)
	Places.buildLobby(r, D.Lobby, event.Ui)
	-- keep the training block and the number stand free of decoration
	do
		local keep: any = require(ReplicatedStorage.Shared.settings.features.FizzPadsConfig).KeepOut
		for _, d in ipairs(r:GetDescendants()) do
			if d:IsA("BasePart") then
				for _, box in ipairs(keep) do
					local p = d.Position - box.Center
					if math.abs(p.X) <= box.Half.X and math.abs(p.Z) <= box.Half.Z then
						d:Destroy()
						break
					end
				end
			end
		end
	end
	Places.buildPlaza(r, D.Plaza, event.Ui)
	Places.buildLane(r, D.Lane)
	Places.buildHubs(r, D)
	r.Parent = folder
	local parts = HalloweenKit.PartCount()
	local counts = {}
	for _, area in ipairs(r:GetChildren()) do
		local n = 0
		for _, d in ipairs(area:GetDescendants()) do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		table.insert(counts, `{area.Name} {n}`)
	end
	print(`[HalloweenKit] built {parts} parts ({table.concat(counts, ", ")}), {#event.Hunt} hunt spots`)
	if parts > D.MaxParts then
		warn(`[HalloweenKit] {parts} parts is over the budget {D.MaxParts}`)
	end
	return r, hunt
end

return HalloweenKit
