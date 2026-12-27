--!strict
-- Keeps the screen quiet for a new player.

local NewPlayers = {}

-- QUIET START. Until your first Evolve (and never-replanted) the HUD hides the Robux offers: top-left
-- pet/pass cards, top-right Robux bubbles, the R$15 gear slots. The Shop still sells everything.
NewPlayers.QuietStart = { UntilTier = 2 }
function NewPlayers.IsQuietStart(player: Player): boolean
	return (player:GetAttribute("TreeTier") or 0) < NewPlayers.QuietStart.UntilTier
		and (player:GetAttribute("Replants") or 0) == 0
end

return NewPlayers
