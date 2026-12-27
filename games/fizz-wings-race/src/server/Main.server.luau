--!strict
-- The only server script. Finds every service, runs Init on all of them, then Start on all of
-- them, lowest Priority first.
-- Init never uses another service; by Start, every service is ready.

type Entry = { name: string, service: any }

local entries: { Entry } = {}
for _, module in script.Parent:GetDescendants() do
	if module:IsA("ModuleScript") then
		local ok, service = pcall(require, module)
		if not ok then
			warn(`[Main] Could not load {module.Name}: {service}`)
		elseif type(service) == "table" and (service.Init or service.Start) then
			table.insert(entries, { name = module.Name, service = service })
		end
	end
end

table.sort(entries, function(a, b)
	local pa, pb = a.service.Priority or 100, b.service.Priority or 100
	if pa ~= pb then
		return pa < pb
	end
	return a.name < b.name
end)

for _, phase in { "Init", "Start" } do
	for _, entry in entries do
		local fn = entry.service[phase]
		if type(fn) == "function" then
			local ok, err = pcall(fn, entry.service)
			if not ok then
				warn(`[Main] {entry.name}:{phase}() failed: {err}`)
			end
		end
	end
end
