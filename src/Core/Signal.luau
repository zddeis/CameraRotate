--!strict
--[[
	Signal.luau

	A minimal pure-Luau signal. Connections expose both `Disconnect` and
	`Destroy` (alias) so the Maid can clean them without special-casing.
]]

local Signal = {}
Signal.__index = Signal

export type Connection = {
	Disconnect: (self: Connection) -> (),
	Destroy: (self: Connection) -> (),
}

export type Signal = typeof(setmetatable(
	{} :: {
		_connections: { (...any) -> () },
		_destroyed: boolean,
	},
	Signal
))

function Signal.new(): Signal
	return setmetatable({
		_connections = {},
		_destroyed = false,
	}, Signal)
end

function Signal:Connect(callback: (...any) -> ()): Connection
	if self._destroyed then
		error("Cannot connect to a destroyed Signal", 2)
	end

	local connections = self._connections
	table.insert(connections, callback)

	local function disconnect()
		local index = table.find(connections, callback)
		if index then
			table.remove(connections, index)
		end
	end

	-- Methods take an explicit (unused) self parameter so callers can use the
	-- same `connection:Disconnect()` / `connection:Destroy()` shape everywhere.
	return {
		Disconnect = function(_self: Connection)
			disconnect()
		end,
		Destroy = function(_self: Connection)
			disconnect()
		end,
	}
end

function Signal:Fire(...: any)
	-- Snapshot first: a callback may connect or disconnect while we iterate.
	local snapshot = table.clone(self._connections)
	for _, callback in snapshot do
		pcall(callback, ...)
	end
end

function Signal:Destroy()
	self._destroyed = true
	table.clear(self._connections)
end

return Signal
