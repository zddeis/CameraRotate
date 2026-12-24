--!nonstrict
--[[
	UI/Hooks/useTheme.luau

	Returns a color getter bound to the current Studio theme and re-renders the
	component whenever Studio switches between light and dark.
]]

local root = script:FindFirstAncestorOfClass("Script") :: Script

local Deps = require(root.Deps)
local Theme = require(root.Core.Theme)

local React = Deps.React

local function useTheme()
	local _, setTick = React.useState(0)

	React.useEffect(function()
		local connection = Theme.onChanged(function()
			setTick(function(tick)
				return tick + 1
			end)
		end)
		return function()
			connection:Disconnect()
		end
	end, {})

	return Theme.getColor
end

return useTheme
