--!nocheck
-- Minimal signal used by the client UI store.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _handlers = {} }, Signal)
end

function Signal:Connect(handler)
	local entry = { handler = handler, connected = true }
	table.insert(self._handlers, entry)
	return {
		Disconnect = function()
			entry.connected = false
			for index, candidate in ipairs(self._handlers) do
				if candidate == entry then
					table.remove(self._handlers, index)
					break
				end
			end
		end,
	}
end

function Signal:Fire(...)
	local snapshot = table.clone(self._handlers)
	for _, entry in ipairs(snapshot) do
		if entry.connected then
			local ok, err = pcall(entry.handler, ...)
			if not ok then
				warn("[RelicRush] signal handler error: " .. tostring(err))
			end
		end
	end
end

function Signal:Clear()
	self._handlers = {}
end

return Signal
