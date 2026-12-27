--!strict
-- The only client script. Works like the server one: Init on every controller, then Start, lowest
-- Priority first.

type Entry = { name: string, controller: any }

local entries: { Entry } = {}
for _, module in script.Parent:GetDescendants() do
	if module:IsA("ModuleScript") then
		local ok, controller = pcall(require, module)
		if not ok then
			warn(`[Main] Could not load {module.Name}: {controller}`)
		elseif type(controller) == "table" and (controller.Init or controller.Start) then
			table.insert(entries, { name = module.Name, controller = controller })
		end
	end
end

table.sort(entries, function(a, b)
	local pa, pb = a.controller.Priority or 100, b.controller.Priority or 100
	if pa ~= pb then
		return pa < pb
	end
	return a.name < b.name
end)

for _, phase in { "Init", "Start" } do
	for _, entry in entries do
		local fn = entry.controller[phase]
		if type(fn) == "function" then
			local ok, err = pcall(fn, entry.controller)
			if not ok then
				warn(`[Main] {entry.name}:{phase}() failed: {err}`)
			end
		end
	end
end
