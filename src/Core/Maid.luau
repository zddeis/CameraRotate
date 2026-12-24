--!strict
--[[
	Maid.luau

	Tracks tasks that need cleanup and cleans them in reverse order (last given,
	first cleaned). The reverse order matters: the UI must unmount before the
	widget it lives in is destroyed.
]]

export type Task = RBXScriptConnection | Instance | () -> () | { [any]: any }

local Maid = {}
Maid.__index = Maid

export type Maid = typeof(setmetatable(
	{} :: {
		_tasks: { Task },
	},
	Maid
))

local function cleanTask(task: Task)
	local taskType = typeof(task)
	if taskType == "function" then
		(task :: () -> ())()
	elseif taskType == "RBXScriptConnection" then
		(task :: RBXScriptConnection):Disconnect()
	elseif taskType == "Instance" then
		(task :: Instance):Destroy()
	elseif taskType == "table" then
		local entry = task :: { [any]: any }
		if entry.Destroy then
			entry:Destroy()
		elseif entry.Disconnect then
			entry:Disconnect()
		end
	end
end

function Maid.new(): Maid
	return setmetatable({
		_tasks = {},
	}, Maid)
end

-- Stores a task and returns it, so callers can write `local x = maid:Give(...)`.
function Maid:Give<T>(task: T): T
	table.insert(self._tasks, task :: any)
	return task
end

function Maid:Clean()
	local tasks = self._tasks
	self._tasks = {}

	for index = #tasks, 1, -1 do
		local task = tasks[index]
		-- One failing task must not stop the rest from being cleaned.
		pcall(cleanTask, task)
	end
end

return Maid
