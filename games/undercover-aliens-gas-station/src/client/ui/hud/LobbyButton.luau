--!strict
-- Back to the lobby, in two taps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local LobbyRemote = Remotes:WaitForChild("BackToLobby") :: RemoteEvent

local HudParts = require(script.Parent.HudParts)

local LobbyButton = {}

-- small lobby button: in Roblox's top bar, right of the menu/chat buttons (only while the store is closed)
local barGui = UI.screen("TopBarButtons", 8)
LobbyButton.lobbyBtn = UI.make(
	"TextButton",
	{
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(120, 30),
		Size = UDim2.fromOffset(120, 40),
		BackgroundColor3 = Color3.fromRGB(30, 34, 30),
		BackgroundTransparency = 0.25,
		FontFace = HudParts.BOLD,
		TextSize = 22,
		TextColor3 = HudParts.WHITE,
		Text = "⌂ Lobby",
		Visible = false,
	},
	barGui
)
UI.corner(LobbyButton.lobbyBtn, 0.5)
-- two taps: the first only arms it ("Tap again ✔" for 3 s), so a stray tap never sends you to the lobby
local lobbyArmedUntil = 0
LobbyButton.lobbyBtn.Activated:Connect(function()
	if os.clock() > lobbyArmedUntil then
		lobbyArmedUntil = os.clock() + 3
		LobbyButton.lobbyBtn.Text = "Tap again ✔"
		task.delay(3, function()
			if os.clock() >= lobbyArmedUntil then
				LobbyButton.lobbyBtn.Text = "⌂ Lobby"
			end
		end)
		return
	end
	lobbyArmedUntil = 0
	LobbyButton.lobbyBtn.Text = "⌂ Lobby"
	LobbyRemote:FireServer()
end)

return LobbyButton
