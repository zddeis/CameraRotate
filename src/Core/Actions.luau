--!strict
--[[
	Actions.luau

	Every DataModel change should run through `:Run(name, fn)` so it lands in a
	named undo waypoint and one failing action cannot break the caller.
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

local Actions = {}
Actions.__index = Actions

export type Actions = typeof(setmetatable({} :: {}, Actions))

function Actions.new(): Actions
	return setmetatable({}, Actions)
end

function Actions:Run(name: string, fn: () -> ()): boolean
	local recording = ChangeHistoryService:TryBeginRecording(name)

	local ok = pcall(fn)

	if recording ~= nil then
		ChangeHistoryService:FinishRecording(
			recording,
			ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel
		)
	end

	return ok
end

return Actions
