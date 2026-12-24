--!strict
--[[
	Config.luau

	Single source of truth for plugin metadata and defaults. Change this file
	first when starting a new plugin from this template.
]]

return {
	Name = "CameraRotate",
	Id = "CameraRotate_v1", -- keep stable: used for widget id + settings keys
	Icon = "rbxassetid://120549633847891",
	Version = "0.1.0",
	EditOnly = true,
	DefaultSettings = {
		cameraRotateSensitivity = 1,
		cameraRotateBind = { "Alt" },
	},
}
