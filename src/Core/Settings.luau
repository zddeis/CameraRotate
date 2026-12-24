--!strict
--[[
	Settings.luau

	Wrapper around plugin:GetSetting / plugin:SetSetting. Settings are namespaced
	with the plugin id so two plugins never collide, and every call is wrapped in
	pcall because Studio can throw while settings are unavailable.
]]

local Signal = require(script.Parent.Signal)

local Settings = {}
Settings.__index = Settings

export type Settings = typeof(setmetatable(
	{} :: {
		_plugin: Plugin,
		_id: string,
		_defaults: { [string]: any },
		Changed: Signal.Signal,
	},
	Settings
))

function Settings.new(plugin: Plugin, id: string, defaults: { [string]: any }): Settings
	return setmetatable({
		_plugin = plugin,
		_id = id,
		_defaults = defaults,
		Changed = Signal.new(),
	}, Settings)
end

function Settings:Get(key: string): any
	local fullKey = self._id .. "_" .. key

	local ok, value = pcall(function()
		return self._plugin:GetSetting(fullKey)
	end)

	if ok and value ~= nil then
		return value
	end
	return self._defaults[key]
end

function Settings:Set(key: string, value: any)
	local fullKey = self._id .. "_" .. key

	local ok = pcall(function()
		self._plugin:SetSetting(fullKey, value)
	end)

	if not ok then
		return
	end

	self.Changed:Fire(key, value)
end

function Settings:Destroy()
	self.Changed:Destroy()
end

return Settings
