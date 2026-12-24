--!nonstrict
--[[
	UI/Components/Label.luau

	Small themed text label. Colors always come from the Studio theme.
]]

local root = script:FindFirstAncestorOfClass("Script") :: Script

local Deps = require(root.Deps)
local useTheme = require(root.UI.Hooks.useTheme)

local React = Deps.React
local e = React.createElement

export type Props = {
	Text: string,
	LayoutOrder: number?,
	Size: UDim2?,
}

local function Label(props: Props)
	local getColor = useTheme()

	return e("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.BuilderSans,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = getColor(Enum.StudioStyleGuideColor.MainText),
		Text = props.Text,
		LayoutOrder = props.LayoutOrder,
		Size = props.Size or UDim2.new(1, 0, 0, 20),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
end

return Label
