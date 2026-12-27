--!strict
-- A small window for things that are not open yet.

local MenuParts = require(script.Parent.MenuParts)
local Windows = require(script.Parent.Windows)

local ComingSoon = {}

-- SOON window
local soonBody
ComingSoon.soonWin, soonBody, ComingSoon.soonScale =
	Windows.window("Soon", 420, 250, "Coming soon!", Color3.fromRGB(255, 160, 40))
ComingSoon.soonIcon = MenuParts.label(soonBody, "", UDim2.new(1, 0, 0, 70), UDim2.new(), 64, nil, 0)
ComingSoon.soonText = MenuParts.label(soonBody, "", UDim2.new(1, -10, 0, 70), UDim2.fromOffset(5, 80), 24, nil, 2.5)
ComingSoon.soonText.TextWrapped = true
ComingSoon.SOON = {
	Eggs = { "🥚", "Eggs & pets are coming soon! Pets will boost your cash and climbing." },
	Rebirth = { "🔄", "Replant is coming soon! Restart your tree for a permanent multiplier." },
}

return ComingSoon
