--[[
	Main plugin script (src/init.server.luau)

	Thin bootstrapper ONLY: it creates the shared context, wires the toolbar and
	CoreGui bind overlay together, mounts the feature and handles cleanup.
	Feature logic belongs in modules (Features/, UI/), never in here.
]]

local RunService = game:GetService("RunService")

local Config = require(script.Config)

-- Core
local Maid = require(script.Core.Maid)
local Settings = require(script.Core.Settings)
local Actions = require(script.Core.Actions)

-- Studio integration
local Toolbar = require(script.Plugin.Toolbar)

-- Features
local CameraRotate = require(script.Features.CameraRotate)

-- UI (the only module that knows which UI library is used)
local BindOverlay = require(script.UI.BindOverlay)

-- Plugins also load inside Play/Run sessions; skip those unless enabled.
if Config.EditOnly and not RunService:IsEdit() then
	return
end

local maid = Maid.new()

-- Register cleanup first so a failed boot still tears down properly.
plugin.Unloading:Connect(function()
	maid:Clean()
end)

local function boot()
	-- Shared context handed to every module that needs it.
	local context = {
		plugin = plugin,
		config = Config,
		maid = maid,
		settings = Settings.new(plugin, Config.Id, Config.DefaultSettings),
		actions = Actions.new(),
		bindCapture = { active = false },
	}

	-- Configurable-bind + mouse-move camera rotation (independent of Studio's camera)
	context.cameraRotate = maid:Give(CameraRotate.new(context))

	local toolbar = maid:Give(Toolbar.new(plugin, Config))

	-- Single toolbar button toggles the minimal CoreGui bind overlay
	local bindOverlay = maid:Give(BindOverlay.new(context))
	context.bindOverlay = bindOverlay

	maid:Give(toolbar.Button.Click:Connect(function()
		bindOverlay:Toggle()
	end))
	maid:Give(bindOverlay.Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		toolbar.Button:SetActive(bindOverlay:IsVisible())
	end))
	toolbar.Button:SetActive(bindOverlay:IsVisible())
end

local ok = xpcall(boot, debug.traceback)
if not ok then
	maid:Clean()
end
