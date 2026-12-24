--!nonstrict
--[[
	UI/BindOverlay.luau

	Minimal CoreGui overlay toggled by the toolbar Bind button. Shows the
	current rotation bind and a Remap button. While remapping, keyboard keys and
	mouse buttons can be pressed together; releasing them saves the new bind.
	Pressing Esc during remap clears the bind to nil (no bind / stops listening).
]]

local root = script:FindFirstAncestorOfClass("Script") :: Script

local Deps = require(root.Deps)
local Label = require(root.UI.Components.Label)
local Button = require(root.UI.Components.Button)
local useTheme = require(root.UI.Hooks.useTheme)
local Bindings = require(root.Core.Bindings)

local React = Deps.React
local ReactRoblox = Deps.ReactRoblox
local e = React.createElement

local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local RELEASE_GUARD_SECONDS = 0.25
local MIN_SENSITIVITY = 0.25
local MAX_SENSITIVITY = 3
local SENSITIVITY_STEP = 0.25

local function keysOf(map: { [string]: boolean }): { string }
	local list = {}
	for token in pairs(map) do
		table.insert(list, token)
	end
	return Bindings.sortTokens(list)
end

local function useBindSetting(context)
	local value, setValue = React.useState(function()
		return Bindings.sanitizeBind(context.settings:Get("cameraRotateBind"))
	end)

	local setBind = React.useCallback(function(newBind)
		context.settings:Set("cameraRotateBind", newBind)
		setValue(newBind)
	end, { context })

	React.useEffect(function()
		local connection = context.settings.Changed:Connect(function(key, changedValue)
			if key == "cameraRotateBind" then
				setValue(Bindings.sanitizeBind(changedValue))
			end
		end)
		return function()
			connection:Disconnect()
		end
	end, { context })

	return value, setBind
end

local function useSensitivitySetting(context)
	local value, setValue = React.useState(function()
		return tonumber(context.settings:Get("cameraRotateSensitivity")) or 1
	end)

	local setSensitivity = React.useCallback(function(newValue)
		context.settings:Set("cameraRotateSensitivity", newValue)
		setValue(newValue)
	end, { context })

	React.useEffect(function()
		local connection = context.settings.Changed:Connect(function(key, changedValue)
			if key == "cameraRotateSensitivity" then
				setValue(tonumber(changedValue) or 1)
			end
		end)
		return function()
			connection:Disconnect()
		end
	end, { context })

	return value, setSensitivity
end

local function BindContent(props)
	local context = props.context
	local gui = props.gui
	local getColor = useTheme()
	local bindSetting, setBind = useBindSetting(context)
	local sensitivity, setSensitivity = useSensitivitySetting(context)

	local capturing, setCapturing = React.useState(false)
	local capturedText, setCapturedText = React.useState("")

	local pressedRef = React.useRef({})
	local capturedRef = React.useRef({})

	local bindText = Bindings.displayBind(bindSetting)
	local currentSensitivity =
		math.clamp(tonumber(sensitivity) or 1, MIN_SENSITIVITY, MAX_SENSITIVITY)

	local function changeSensitivity(delta: number)
		local nextValue = math.clamp(currentSensitivity + delta, MIN_SENSITIVITY, MAX_SENSITIVITY)
		setSensitivity(nextValue)
	end

	local cancelCapture = React.useCallback(function()
		pressedRef.current = {}
		capturedRef.current = {}
		context.bindCapture.active = false
		setCapturing(false)
		setCapturedText("")
	end, { context })

	local clearBindAndCancel = function()
		setBind({})
		cancelCapture()
	end

	local startCapturing = function()
		if capturing then
			return
		end
		pressedRef.current = {}
		capturedRef.current = {}
		context.bindCapture.active = true
		setCapturedText("")
		setCapturing(true)
	end

	React.useEffect(function()
		if not capturing then
			return
		end

		local ignoreLeftUntil = os.clock() + RELEASE_GUARD_SECONDS

		local function handleEscape(input: InputObject): boolean
			if
				input.UserInputType == Enum.UserInputType.Keyboard
				and input.KeyCode == Enum.KeyCode.Escape
			then
				clearBindAndCancel()
				return true
			end
			return false
		end

		local beganConnection = UserInputService.InputBegan:Connect(function(input: InputObject)
			if handleEscape(input) then
				return
			end

			local token = Bindings.tokenFromInput(input)
			if token == nil then
				return
			end
			if token == "MouseButton1" and os.clock() < ignoreLeftUntil then
				return
			end

			pressedRef.current[token] = true
			if not capturedRef.current[token] then
				capturedRef.current[token] = true
				setCapturedText(Bindings.displayBind(keysOf(capturedRef.current)))
			end
		end)

		local endedConnection = UserInputService.InputEnded:Connect(function(input: InputObject)
			if handleEscape(input) then
				return
			end

			local token = Bindings.tokenFromInput(input)
			if token == nil then
				return
			end
			if token == "MouseButton1" and os.clock() < ignoreLeftUntil then
				return
			end

			pressedRef.current[token] = nil
			local tokens = keysOf(capturedRef.current)
			if #tokens > 0 and next(pressedRef.current) == nil then
				context.bindCapture.active = false
				setBind(tokens)
				pressedRef.current = {}
				capturedRef.current = {}
				setCapturing(false)
				setCapturedText("")
			end
		end)

		local focusConnection = UserInputService.WindowFocusReleased:Connect(function()
			cancelCapture()
		end)

		local enabledConnection = gui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not gui.Enabled then
				cancelCapture()
			end
		end)

		return function()
			beganConnection:Disconnect()
			endedConnection:Disconnect()
			focusConnection:Disconnect()
			enabledConnection:Disconnect()
		end
	end, { capturing, gui, context, setBind, cancelCapture })

	React.useEffect(function()
		return function()
			context.bindCapture.active = false
		end
	end, { context })

	local labelText = if capturing
		then (if capturedText == ""
			then "Bind: press inputs (Esc = none)"
			else `Bind: {capturedText}`)
		else `Bind: {bindText}`

	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 80),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = getColor(Enum.StudioStyleGuideColor.MainBackground),
		BorderColor3 = getColor(Enum.StudioStyleGuideColor.Border),
		BorderSizePixel = 1,
	}, {
		Layout = e("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Padding = e("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}),
		BindLabel = e(Label, {
			Text = labelText,
			LayoutOrder = 1,
		}),
		SensitivityRow = e("Frame", {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
		}, {
			Layout = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
			Label = e(Label, {
				Text = "Sensitivity",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(82, 20),
			}),
			DecreaseButton = e(Button, {
				Text = "-",
				LayoutOrder = 2,
				Size = UDim2.fromOffset(26, 22),
				OnActivated = function()
					changeSensitivity(-SENSITIVITY_STEP)
				end,
			}),
			Value = e(Label, {
				Text = string.format("x%.2f", currentSensitivity),
				LayoutOrder = 3,
				Size = UDim2.fromOffset(52, 20),
			}),
			IncreaseButton = e(Button, {
				Text = "+",
				LayoutOrder = 4,
				Size = UDim2.fromOffset(26, 22),
				OnActivated = function()
					changeSensitivity(SENSITIVITY_STEP)
				end,
			}),
		}),
		RemapButton = e(Button, {
			Text = if capturing then "Listening..." else "Remap bind",
			LayoutOrder = 3,
			Disabled = capturing,
			OnActivated = startCapturing,
		}),
	})
end

local BindOverlay = {}
BindOverlay.__index = BindOverlay

function BindOverlay.new(context)
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CameraRotateBindGui"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 100
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Archivable = false
	screenGui.Enabled = false
	screenGui.Parent = CoreGui

	local reactRoot = ReactRoblox.createRoot(screenGui)
	reactRoot:render(e(BindContent, { context = context, gui = screenGui }))

	return setmetatable({
		Gui = screenGui,
		_reactRoot = reactRoot,
	}, BindOverlay)
end

function BindOverlay:IsVisible(): boolean
	return self.Gui.Enabled
end

function BindOverlay:Toggle(): boolean
	self.Gui.Enabled = not self.Gui.Enabled
	return self.Gui.Enabled
end

function BindOverlay:Destroy()
	pcall(function()
		self._reactRoot:unmount()
	end)
	if self.Gui ~= nil then
		self.Gui:Destroy()
	end
end

return BindOverlay
