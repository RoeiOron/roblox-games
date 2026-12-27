--!strict
-- Tiny signal used by services and controllers.
--   local s = Signal.new()
--   local c = s:Connect(fn)   c:Disconnect()
--   s:Once(fn)  s:Fire(...)  s:Wait() -> ...  s:DisconnectAll()
-- Handlers run in their own thread (task.spawn), so a yielding handler never blocks Fire.

local Signal = {}
Signal.__index = Signal

function Signal.new(): any
	return setmetatable({ _slots = {} }, Signal)
end

function Signal.Connect(self: any, fn: (...any) -> ()): any
	local slots = self._slots
	local slot: any = { fn = fn, Connected = true }
	function slot.Disconnect(_: any)
		if not slot.Connected then
			return
		end
		slot.Connected = false
		local index = table.find(slots, slot)
		if index then
			table.remove(slots, index)
		end
	end
	table.insert(slots, slot)
	return slot
end

function Signal.Once(self: any, fn: (...any) -> ()): any
	local connection: any
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end

function Signal.Fire(self: any, ...: any)
	for _, slot in ipairs(table.clone(self._slots)) do
		if slot.Connected then
			task.spawn(slot.fn, ...)
		end
	end
end

function Signal.Wait(self: any): ...any
	local thread = coroutine.running()
	self:Once(function(...)
		task.spawn(thread, ...)
	end)
	return coroutine.yield()
end

function Signal.DisconnectAll(self: any)
	for _, slot in ipairs(self._slots) do
		slot.Connected = false
	end
	table.clear(self._slots)
end

return Signal
