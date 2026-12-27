--!strict
-- Messages between client files, such as OpenWindow and PlaySfx. Whoever asks first creates the
-- event, so the order
-- in which files load does not matter.

local ClientEvents = {}

ClientEvents.folder = script

function ClientEvents.find(name: string): BindableEvent?
	return script:FindFirstChild(name) :: BindableEvent?
end

function ClientEvents.get(name: string): BindableEvent
	local event = ClientEvents.find(name)
	if event then
		return event
	end
	local new = Instance.new("BindableEvent")
	new.Name = name
	new.Parent = script
	return new
end

return ClientEvents
