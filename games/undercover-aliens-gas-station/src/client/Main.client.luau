--!strict
-- The only client script. Every file checks whether it belongs in the lobby or in the station.

-- Each file starts itself when it is loaded. task.spawn keeps one slow or broken file from stopping the rest.
local function start(module: ModuleScript)
	task.spawn(function()
		(require :: any)(module)
	end)
end

-- both
start(script.Parent.ui.TeleportScreen)
start(script.Parent.ui.ButtonFeedback)
start(script.Parent.story.Intro)
start(script.Parent.audio.Music)
start(script.Parent.character.FirstPerson)
start(script.Parent.ui.FeedbackWindow)
start(script.Parent.dev.DevPanel)

-- lobby
start(script.Parent.lobby.LobbyHud)
start(script.Parent.lobby.LobbyGuide)
start(script.Parent.lobby.LobbyEffects)
start(script.Parent.lobby.LobbySocial)
start(script.Parent.lobby.AutoStart)
start(script.Parent.lobby.DisguiseLab)
start(script.Parent.lobby.DailyWheel)

-- station
start(script.Parent.ui.hud.Hud)
start(script.Parent.story.ArrivalCam)
start(script.Parent.tutorial.Welcome)
start(script.Parent.tutorial.Guide)
start(script.Parent.input.PromptFocus)
start(script.Parent.input.Drop)
start(script.Parent.character.HoldPose)
start(script.Parent.ui.RegisterScreen)
start(script.Parent.ui.PriceTag)
start(script.Parent.ui.FuelScreen)
start(script.Parent.ui.PhotoCamera)
start(script.Parent.ui.computer.AlienScreen)

-- Halloween
start(script.Parent.events.halloween.HalloweenEffects)
start(script.Parent.events.halloween.HalloweenLobby)
start(script.Parent.events.halloween.CandyShop)
