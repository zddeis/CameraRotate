--!strict
--[[
	Toolbar.luau

	Creates the plugin's toolbar and its single toggle button. The button is owned
	by the main script, which wires its Click to the CoreGui bind overlay.
]]

-- selene:allow(unused_variable) -- config module is referenced only as a type source
local ConfigModule = require(script.Parent.Parent.Config)
export type Config = typeof(ConfigModule)

local Toolbar = {}
Toolbar.__index = Toolbar

export type Toolbar = typeof(setmetatable(
	{} :: {
		_toolbar: PluginToolbar,
		Button: PluginToolbarButton,
	},
	Toolbar
))

function Toolbar.new(plugin: Plugin, config: Config): Toolbar
	local toolbar = plugin:CreateToolbar(config.Name)
	local button =
		toolbar:CreateButton(config.Id, `Toggle {config.Name} bind UI`, config.Icon, config.Name)
	button.ClickableWhenViewportHidden = true

	return setmetatable({
		_toolbar = toolbar,
		Button = button,
	}, Toolbar)
end

function Toolbar:Destroy()
	self._toolbar:Destroy()
end

return Toolbar
