--!strict
--[[
	Core/Bindings.luau

	Input bind helpers shared by the camera feature, the dock widget, and the
	CoreGui bind overlay. A bind is a list of tokens that must all be held at the
	same time. Tokens are keyboard key names (e.g. "F", "Space"), modifier groups
	("Alt", "Shift", "Ctrl"), or mouse buttons ("MouseButton1" ...).
]]

local UserInputService = game:GetService("UserInputService")

local Bindings = {}

export type Bind = { string }

local DEFAULT_BIND: Bind = { "Alt" }

local KEY_MODIFIER_TOKENS: { [string]: string } = {
	LeftAlt = "Alt",
	RightAlt = "Alt",
	LeftShift = "Shift",
	RightShift = "Shift",
	LeftControl = "Ctrl",
	RightControl = "Ctrl",
}

local MODIFIER_ORDER: { [string]: number } = {
	Alt = 1,
	Shift = 2,
	Ctrl = 3,
}

local MOUSE_DISPLAY_NAMES: { [string]: string } = {
	MouseButton1 = "Mouse1",
	MouseButton2 = "Mouse2",
	MouseButton3 = "Mouse3",
}

local function enumLookup(enumType: any, name: string): any
	local ok, value = pcall(function()
		return enumType[name]
	end)
	if ok then
		return value
	end
	return nil
end

local function tokenRank(token: string): (number, number)
	local modifierRank = MODIFIER_ORDER[token]
	if modifierRank ~= nil then
		return modifierRank, 0
	end

	local buttonNumber = string.match(token, "^MouseButton(%d+)$")
	if buttonNumber ~= nil then
		return 4, tonumber(buttonNumber) or 0
	end

	return 5, 0
end

function Bindings.defaultBind(): Bind
	return table.clone(DEFAULT_BIND)
end

function Bindings.tokenFromInput(input: InputObject): string?
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Enum.KeyCode.None then
			return nil
		end
		local keyName = input.KeyCode.Name
		return KEY_MODIFIER_TOKENS[keyName] or keyName
	end

	local typeName = input.UserInputType.Name
	if string.match(typeName, "^MouseButton%d+$") ~= nil then
		return typeName
	end

	return nil
end

function Bindings.isTokenValid(token: string): boolean
	if MODIFIER_ORDER[token] ~= nil then
		return true
	end
	if string.match(token, "^MouseButton%d+$") ~= nil then
		return enumLookup(Enum.UserInputType, token) ~= nil
	end
	if token == "Unknown" then
		return false
	end
	return enumLookup(Enum.KeyCode, token) ~= nil
end

function Bindings.sortTokens(tokens: { string }): Bind
	local copy = table.clone(tokens)
	table.sort(copy, function(a: string, b: string): boolean
		local rankA, numberA = tokenRank(a)
		local rankB, numberB = tokenRank(b)
		if rankA ~= rankB then
			return rankA < rankB
		end
		if numberA ~= numberB then
			return numberA < numberB
		end
		return a < b
	end)
	return copy
end

function Bindings.sanitizeBind(value: any): Bind
	if type(value) ~= "table" then
		return {}
	end

	local result: Bind = {}
	local seen: { [string]: boolean } = {}
	for _, token in ipairs(value) do
		if type(token) == "string" and not seen[token] and Bindings.isTokenValid(token) then
			seen[token] = true
			table.insert(result, token)
		end
	end

	return Bindings.sortTokens(result)
end

function Bindings.isTokenDown(token: string): boolean
	if token == "Alt" then
		return UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)
	end
	if token == "Shift" then
		return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
	end
	if token == "Ctrl" then
		return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
	end

	if string.match(token, "^MouseButton%d+$") ~= nil then
		local inputType = enumLookup(Enum.UserInputType, token)
		if inputType == nil then
			return false
		end
		return UserInputService:IsMouseButtonPressed(inputType)
	end

	local keyCode = enumLookup(Enum.KeyCode, token)
	if keyCode == nil then
		return false
	end
	return UserInputService:IsKeyDown(keyCode)
end

function Bindings.isBindDown(value: any): boolean
	local bind = Bindings.sanitizeBind(value)
	if #bind == 0 then
		return false
	end
	for _, token in ipairs(bind) do
		if not Bindings.isTokenDown(token) then
			return false
		end
	end
	return true
end

function Bindings.displayToken(token: string): string
	return MOUSE_DISPLAY_NAMES[token] or token
end

function Bindings.displayBind(value: any): string
	local bind = Bindings.sanitizeBind(value)
	if #bind == 0 then
		return "None"
	end

	local names: { string } = {}
	for _, token in ipairs(bind) do
		table.insert(names, Bindings.displayToken(token))
	end
	return table.concat(names, " + ")
end

return Bindings
