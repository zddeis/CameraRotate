--[[
	Deps.luau

	The single place where the UI library is required. Every UI file gets React and
	ReactRoblox from here, so swapping the UI library later means editing one file.
]]

local Packages = script.Parent.Packages

return {
	React = require(Packages.React),
	ReactRoblox = require(Packages.ReactRoblox),
}
