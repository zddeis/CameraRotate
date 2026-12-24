--!strict
--[[
	Features/CameraRotate.luau

	Rotate the Studio edit-mode camera in place while a configurable input bind
	is held and the mouse moves (no mouse buttons required for the default Alt
	bind). The bind is stored in settings as `cameraRotateBind`.

	Works independently of Studio's built-in camera controller by temporarily
	switching the current camera to Scriptable while rotating, then restoring its
	original CameraType when the bind is released.
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Bindings = require(script.Parent.Parent.Core.Bindings)

local BASE_SENSITIVITY = 0.005
local MIN_PITCH = math.rad(-89)
local MAX_PITCH = math.rad(89)
local DEFAULT_SENSITIVITY = 1

export type BindCaptureState = {
	active: boolean,
}

export type Context = {
	settings: any,
	bindCapture: BindCaptureState?,
	[any]: any,
}

local CameraRotate = {}
CameraRotate.__index = CameraRotate

export type CameraRotate = typeof(setmetatable(
	{} :: {
		_context: Context,
		_rotating: boolean,
		_camera: Camera?,
		_previousCameraType: Enum.CameraType?,
		_position: Vector3,
		_yaw: number,
		_pitch: number,
		_lastMousePosition: Vector2?,
		_connections: { RBXScriptConnection },
	},
	CameraRotate
))

function CameraRotate.new(context: Context): CameraRotate
	local self = setmetatable({
		_context = context,
		_rotating = false,
		_camera = nil,
		_previousCameraType = nil,
		_position = Vector3.zero,
		_yaw = 0,
		_pitch = 0,
		_lastMousePosition = nil,
		_connections = {},
	}, CameraRotate)

	self:_connect()
	return self
end

function CameraRotate:_connect()
	local function add(connection: RBXScriptConnection)
		table.insert(self._connections, connection)
	end

	add(UserInputService.WindowFocusReleased:Connect(function()
		self:_endRotation()
	end))

	-- Poll every frame so rotation is continuous while the bind is held and
	-- stops immediately when the input is released.
	add(RunService.RenderStepped:Connect(function()
		self:_step()
	end))
end

function CameraRotate:_getSensitivity(): number
	local value = tonumber(self._context.settings:Get("cameraRotateSensitivity"))
	if value == nil or value <= 0 then
		return DEFAULT_SENSITIVITY
	end
	return value
end

function CameraRotate:_getBind(): Bindings.Bind
	return Bindings.sanitizeBind(self._context.settings:Get("cameraRotateBind"))
end

function CameraRotate:_isCapturing(): boolean
	local capture = self._context.bindCapture
	return capture ~= nil and capture.active == true
end

function CameraRotate:_beginRotation()
	local camera = workspace.CurrentCamera
	if camera == nil then
		return
	end

	local cframe = camera.CFrame
	local pitch, yaw = cframe:ToOrientation()

	self._camera = camera
	self._previousCameraType = camera.CameraType
	self._position = cframe.Position
	self._pitch = pitch
	self._yaw = yaw
	self._lastMousePosition = nil
	self._rotating = true

	-- Take the camera away from Studio's built-in camera controller while the
	-- input is active so a locked/broken Studio camera cannot fight us.
	camera.CameraType = Enum.CameraType.Scriptable
end

function CameraRotate:_endRotation()
	if not self._rotating then
		return
	end

	self._rotating = false
	self._lastMousePosition = nil

	local camera = self._camera
	local previousType = self._previousCameraType or Enum.CameraType.Custom
	self._camera = nil
	self._previousCameraType = nil

	if camera ~= nil and camera.Parent ~= nil then
		pcall(function()
			camera.CameraType = previousType
		end)
	end
end

function CameraRotate:_step()
	local mouseActive = not self:_isCapturing() and Bindings.isBindDown(self:_getBind())

	if not mouseActive then
		if self._rotating then
			self:_endRotation()
		end
		return
	end

	if not self._rotating then
		self:_beginRotation()
		if not self._rotating then
			return
		end
	end

	local camera = self._camera
	if camera == nil or camera.Parent == nil or workspace.CurrentCamera ~= camera then
		self:_endRotation()
		return
	end

	-- GetMouseDelta is unreliable for edit-mode plugins without a captured
	-- mouse button, so derive the delta from GetMouseLocation instead.
	local location = UserInputService:GetMouseLocation()
	local lastLocation = self._lastMousePosition
	self._lastMousePosition = location

	if lastLocation ~= nil then
		local delta = location - lastLocation
		local factor = BASE_SENSITIVITY * self:_getSensitivity()
		self._yaw -= delta.X * factor
		self._pitch = math.clamp(self._pitch - delta.Y * factor, MIN_PITCH, MAX_PITCH)
	end

	camera.CFrame = CFrame.new(self._position) * CFrame.fromOrientation(self._pitch, self._yaw, 0)
end

function CameraRotate:Destroy()
	self:_endRotation()
	for _, connection in ipairs(self._connections) do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

return CameraRotate
