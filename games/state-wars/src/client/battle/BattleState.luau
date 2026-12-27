--!strict
-- The battle on screen right now and what the player is dragging.

local BattleState: any = {}

BattleState.current = nil :: any
BattleState.selected = {} :: { number }
BattleState.isSelected = {} :: { [number]: boolean }
BattleState.inputMode = "none" -- none | drag | sticky
BattleState.activeInput = nil :: any
BattleState.PAD_INPUT = { gamepad = true } -- activeInput while the gamepad A button is held
BattleState.pressPos = Vector2.zero
BattleState.pressRegion = nil :: number?
BattleState.moved = false
BattleState.pointerWorld = nil :: Vector3?
BattleState.hoverRegion = nil :: number?

return BattleState
