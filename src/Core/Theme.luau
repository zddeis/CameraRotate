--!strict
--[[
	Theme.luau

	Thin wrapper over the Studio style guide so nothing else has to know about
	`settings().Studio`. Components should always read colors through this.
]]

local Theme = {}

function Theme.getColor(
	guide: Enum.StudioStyleGuideColor,
	modifier: Enum.StudioStyleGuideModifier?
): Color3
	return settings().Studio.Theme:GetColor(
		guide,
		modifier or Enum.StudioStyleGuideModifier.Default
	)
end

function Theme.onChanged(callback: () -> ()): RBXScriptConnection
	return settings().Studio.ThemeChanged:Connect(callback)
end

return Theme
