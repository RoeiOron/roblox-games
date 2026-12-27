--!strict
-- Whether the player is climbing. In its own file because both the screen and the climbing need
-- it.

local ClimbFlag: any = {}

ClimbFlag.climbing = false -- set by the climbing code at the bottom (declared early for the HUD)

return ClimbFlag
