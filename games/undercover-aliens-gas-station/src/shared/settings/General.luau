--!strict
-- Names, currency names and money formatting.

local General = {}

General.GameTitle = "Undercover Aliens Gas Station"
-- the lobby place id. 0 = this place (the lobby and the station share one place)
General.LobbyPlaceId = 0

General.MoneyName = "Space Bucks"
General.PointsName = "Alien Points"
-- the Alien Screen desktop picture (rbxassetid://...); "" = the drawn wallpaper
General.AlienPcWallpaper = "rbxassetid://81098624166640"

-- money helpers (shared so client and server format identically)
function General.fmt(cents: number): string
	local neg = cents < 0
	cents = math.abs(math.floor(cents + 0.5))
	return string.format("%s$%d.%02d", if neg then "-" else "", cents // 100, cents % 100)
end

return General
