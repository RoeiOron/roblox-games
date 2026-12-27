--!strict
-- The only client script: builds every screen, then hands the tutorial and the wheel what they
-- need.

local camera = workspace.CurrentCamera

local Remotes = require(script.Parent.Remotes)
require(script.Parent.ui.Theme)
local Screen = require(script.Parent.ui.Screen)
require(script.Parent.ui.Widgets)
local UI = require(script.Parent.ui.UI)
require(script.Parent.map.MapDrawing)
local MyProfile = require(script.Parent.menu.MyProfile)
local MenuFrame = require(script.Parent.menu.MenuFrame)
local Lobby = require(script.Parent.menu.Lobby)
local Tabs = require(script.Parent.menu.Tabs)
require(script.Parent.audio.Music)
require(script.Parent.audio.SoundEffects)
local WaitingPopups = require(script.Parent.menu.WaitingPopups)
require(script.Parent.menu.UpgradesPage)
require(script.Parent.menu.Pages)
require(script.Parent.menu.PackArt)
local PackOpening = require(script.Parent.menu.PackOpening)
local WorldMap = require(script.Parent.map.WorldMap)
local MenuRefresh = require(script.Parent.menu.MenuRefresh)
local BattleHud = require(script.Parent.battle.BattleHud)
local ResultScreen = require(script.Parent.battle.ResultScreen)
local BattleState = require(script.Parent.battle.BattleState)
require(script.Parent.battle.Bases)
require(script.Parent.battle.Selection)
require(script.Parent.battle.BattleCamera)
require(script.Parent.battle.BattleView)
require(script.Parent.battle.ArmyColors)
require(script.Parent.battle.BattleUpdates)
require(script.Parent.battle.MarchingTroops)
require(script.Parent.input.DragToAttack)
require(script.Parent.input.Gamepad)
require(script.Parent.battle.PlayFlow)
require(script.Parent.battle.BattleEnd)

camera.CameraType = Enum.CameraType.Scriptable
UI.Stats.init(UI.pageCtx())
UI.Tut.init({
	R = Remotes,
	gui = Screen.gui,
	camera = camera,
	menu = MenuFrame.menu,
	playBtn = Lobby.playBtn,
	abilityBtn = BattleHud.abilityBtn,
	hint = BattleHud.hint,
	result = ResultScreen.result,
	packPop = PackOpening.packPop,
	queue = WaitingPopups.queue,
	pageBody = MenuFrame.pageBody,
	tabBtns = UI.tabBtns,
	pvpBtn = UI.pvpBtn,
	squad = UI.Squad,
	getG = function()
		return BattleState.current
	end,
	getProfile = function()
		return MyProfile.profile
	end,
	getActiveTab = function()
		return Tabs.activeTab
	end,
	scale = function()
		return UI.scale
	end,
})
UI.Wheel.init({
	R = Remotes,
	uiRoot = Screen.uiRoot,
	menu = MenuFrame.menu,
	home = Lobby.home,
	result = ResultScreen.result,
	packPop = PackOpening.packPop,
	queue = WaitingPopups.queue,
	Art = UI.Art,
	getProfile = function()
		return MyProfile.profile
	end,
	getG = function()
		return BattleState.current
	end,
	getActiveTab = function()
		return Tabs.activeTab
	end,
	sfx = function(k: string, s: number?, v: number?)
		return UI.sfx(k, s, v)
	end,
	queuePack = function(res: any)
		UI.queuePack(res)
	end,
	tutBusy = function()
		local t = Screen.gui:FindFirstChild("Tutorial")
		return t ~= nil and (t :: GuiObject).Visible
	end,
})
task.defer(function()
	MenuRefresh.refreshMenu()
	WorldMap.showOverviewCamera()
end)
