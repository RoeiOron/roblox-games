--!strict
-- Updates every menu part when a new profile arrives.

local Remotes = require(script.Parent.Parent.Remotes)
local MyProfile = require(script.Parent.MyProfile)
local MenuFrame = require(script.Parent.MenuFrame)
local Lobby = require(script.Parent.Lobby)
local Tabs = require(script.Parent.Tabs)
local WorldMap = require(script.Parent.Parent.map.WorldMap)

local MenuRefresh = {}

function MenuRefresh.refreshMenu()
	Lobby.playLevelLbl.Text = "LEVEL " .. MyProfile.profile.Level
	Lobby.coinsLbl.Text = tostring(MyProfile.profile.Coins or 0)
	Lobby.gemsLbl.Text = tostring(MyProfile.profile.Gems or 0)
	Lobby.tokensLbl.Text = tostring(MyProfile.profile.Tokens or 0)
	Lobby.colorPick.Visible = MyProfile.profile.ColorChosen == false
	Lobby.stageRow.Visible = not Lobby.colorPick.Visible
	Lobby.cardsRow.Visible = not Lobby.colorPick.Visible
	for id, st in Lobby.brushes do
		(st :: any).Thickness = if MyProfile.profile.Color == id then 4 else 0
	end
	Lobby.renderHomeUpgrades()
	Tabs.refreshNav()
	WorldMap.buildOverview()
	if MenuFrame.menu.Visible then
		WorldMap.showOverviewCamera()
	end
	if MenuFrame.page.Visible then
		Tabs.renderPage()
	end
end

Remotes.Profile.OnClientEvent:Connect(function(p: any)
	MyProfile.profile = p
	MenuRefresh.refreshMenu()
end)
Remotes.Profile:FireServer()

return MenuRefresh
