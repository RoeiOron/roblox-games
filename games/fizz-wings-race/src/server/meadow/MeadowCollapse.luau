--!strict
-- Buildings on the meadow that fall apart when a bomb hits them.

local RunService = game:GetService("RunService")

local CollapseState = require(script.Parent.CollapseState)
local Structures = require(script.Parent.Structures)
local FallingChunks = require(script.Parent.FallingChunks)

local Blast = require(script.Parent.Blast)
require(script.Parent.Tipping)

local MeadowCollapse = { Priority = 41 }

-- the 300 s reset: everything is put back
function MeadowCollapse.Reset()
	CollapseState.epoch += 1
	table.clear(CollapseState.chunks)
	CollapseState.shardRoot:ClearAllChildren()
	for _, o in ipairs(CollapseState.originals) do
		if o.parent.Parent then
			o.part.Parent = o.parent
		end
	end
	table.clear(CollapseState.originals)
	for _, st in ipairs(CollapseState.structures) do
		st.built = false
		table.clear(st.blocks)
		table.clear(st.loose)
		st.folder = nil
	end
	CollapseState.liveShards = 0
end

function MeadowCollapse:Init()
	CollapseState.shardRoot = Instance.new("Folder")
	CollapseState.shardRoot.Name = "MeadowShards"
	CollapseState.shardRoot.Parent = workspace
end

function MeadowCollapse:Start()
	if not CollapseState.registered then
		Structures.register()
	end
	RunService.Heartbeat:Connect(function()
		if #CollapseState.chunks > 0 then
			FallingChunks.monitor()
		end
	end)
end

MeadowCollapse.IsStructurePart = Structures.IsStructurePart
MeadowCollapse.Blast = Blast.Blast

return MeadowCollapse
