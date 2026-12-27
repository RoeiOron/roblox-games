--!strict
--[[
	ONE place that turns keyboard words
	into the right words for the device you play on.

	  PC      "Press E to plant"  (unchanged)
	  Phone   "Tap to plant"
	  Xbox    "Press X to plant"   (our prompts use the default GamepadKeyCode = ButtonX)

	Server code and tutorial text keep writing "Press E" / "Hold E" / "(E)"; the CLIENT calls
	InputText.fix(text) right before showing it (the server can't know your device).
	InputText.changed(fn) runs fn when you switch device (e.g. plug in a controller).
]]

local UserInputService = game:GetService("UserInputService")

local InputText = {}

-- "Keyboard" | "Touch" | "Gamepad": what the player is using right now
function InputText.kind(): string
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		if pref == Enum.PreferredInput.Touch then
			return "Touch"
		elseif pref == Enum.PreferredInput.Gamepad then
			return "Gamepad"
		end
		return "Keyboard"
	end
	-- older engines: guess from the last input
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "Touch"
	elseif last.Name:find("Gamepad") then
		return "Gamepad"
	elseif UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Touch"
	end
	return "Keyboard"
end

-- Lua patterns, applied in order (longer phrases first)
local RULES = {
	Touch = {
		{ "%(press E%)", "(tap)" },
		{ " %(E%)", "" },
		{ "Press E again", "Tap again" },
		{ "press E again", "tap again" },
		{ "Press E", "Tap" },
		{ "press E", "tap" },
		{ "Hold E", "Hold the button" },
		{ "hold E", "hold the button" },
	},
	Gamepad = {
		{ "%(E%)", "(X)" },
		{ "Press E", "Press X" },
		{ "press E", "press X" },
		{ "Hold E", "Hold X" },
		{ "hold E", "hold X" },
	},
}

function InputText.fix(text: string, kind: string?): string
	local rules = RULES[kind or InputText.kind()]
	if not rules or type(text) ~= "string" then
		return text
	end
	for _, r in rules do
		text = text:gsub(r[1], r[2])
	end
	return text
end

local listeners: { () -> () } = {}
local lastKind = InputText.kind()
local function check()
	local k = InputText.kind()
	if k ~= lastKind then
		lastKind = k
		for _, fn in listeners do
			task.spawn(fn)
		end
	end
end
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(check)
end)
UserInputService.LastInputTypeChanged:Connect(check)

function InputText.changed(fn: () -> ())
	table.insert(listeners, fn)
end

return InputText
