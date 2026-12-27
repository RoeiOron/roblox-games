--!strict
-- Which of your bases are picked.

local BattleState = require(script.Parent.BattleState)

local Selection = {}

function Selection.clearSelection()
	for _, id in BattleState.selected do
		if BattleState.current and BattleState.current.regions[id] then
			BattleState.current.regions[id].ring.Transparency = 1
		end
	end
	table.clear(BattleState.selected)
	table.clear(BattleState.isSelected)
end
function Selection.addSel(id: number)
	if BattleState.isSelected[id] then
		return
	end
	BattleState.isSelected[id] = true
	table.insert(BattleState.selected, id)
	BattleState.current.regions[id].ring.Transparency = 0.45
end

return Selection
