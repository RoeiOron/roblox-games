--!strict
-- Finding the character of a player, or the player behind a character.

local Players = game:GetService("Players")

local Characters = {}

function Characters.root(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The root part, but only while the player is alive.
function Characters.livingRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return Characters.root(player)
end

-- The living player whose body part touched something.
function Characters.fromTouch(hit: BasePart): Player?
	local character = hit.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return Players:GetPlayerFromCharacter(character)
end

return Characters
