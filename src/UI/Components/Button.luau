--!nonstrict
--[[
	UI/Components/Button.luau

	Themed button. Background and text use the Studio theme with the Hover /
	Pressed / Disabled modifiers, tracked manually so AutoButtonColor stays off.
]]

local root = script:FindFirstAncestorOfClass("Script") :: Script

local Deps = require(root.Deps)
local useTheme = require(root.UI.Hooks.useTheme)

local React = Deps.React
local e = React.createElement

local Modifier = Enum.StudioStyleGuideModifier

export type Props = {
	Text: string,
	OnActivated: (() -> ())?,
	LayoutOrder: number?,
	Size: UDim2?,
	Disabled: boolean?,
}

local function Button(props: Props)
	local getColor = useTheme()
	local hovered, setHovered = React.useState(false)
	local pressed, setPressed = React.useState(false)

	local modifier = if props.Disabled
		then Modifier.Disabled
		elseif pressed then Modifier.Pressed
		elseif hovered then Modifier.Hover
		else Modifier.Default

	return e("TextButton", {
		BackgroundColor3 = getColor(Enum.StudioStyleGuideColor.Button, modifier),
		TextColor3 = getColor(Enum.StudioStyleGuideColor.ButtonText, modifier),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.BuilderSans,
		TextSize = 16,
		Text = props.Text,
		LayoutOrder = props.LayoutOrder,
		Size = props.Size or UDim2.new(1, 0, 0, 28),

		[React.Event.Activated] = function()
			if not props.Disabled and props.OnActivated then
				props.OnActivated()
			end
		end,
		[React.Event.MouseEnter] = function()
			setHovered(true)
		end,
		[React.Event.MouseLeave] = function()
			setHovered(false)
			setPressed(false)
		end,
		[React.Event.MouseButton1Down] = function()
			setPressed(true)
		end,
		[React.Event.MouseButton1Up] = function()
			setPressed(false)
		end,
	})
end

return Button
