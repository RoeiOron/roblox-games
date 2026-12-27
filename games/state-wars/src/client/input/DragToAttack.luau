--!strict
-- Dragging from your bases to a target, by mouse or finger.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Shared.settings)
local camera = workspace.CurrentCamera

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local UI = require(script.Parent.Parent.ui.UI)
local MapDrawing = require(script.Parent.Parent.map.MapDrawing)
local BattleHud = require(script.Parent.Parent.battle.BattleHud)
local ResultScreen = require(script.Parent.Parent.battle.ResultScreen)
local BattleState = require(script.Parent.Parent.battle.BattleState)
local Bases = require(script.Parent.Parent.battle.Bases)
local Selection = require(script.Parent.Parent.battle.Selection)

local DragToAttack = {}

function DragToAttack.regionAtScreen(pos: Vector2): number?
	if not BattleState.current then
		return nil
	end
	local ray = camera:ScreenPointToRay(pos.X, pos.Y)
	local Y = Config.MapY
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil
	end
	local t = (Y - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return nil
	end
	local p = ray.Origin + ray.Direction * t
	BattleState.pointerWorld = p
	-- generous hit on bases first, then the state shapes
	for i, r in BattleState.current.regions do
		if (r.x - p.X) ^ 2 + (r.z - p.Z) ^ 2 < 6 * Theme.VIS * Theme.VIS then
			return i
		end
	end
	for i, r in BattleState.current.regions do
		for _, poly in r.polys do
			if MapDrawing.pointInPoly(p.X, p.Z, poly) then
				return i
			end
		end
	end
	return nil
end

-- base (city hall) under the pointer only, not the whole state: used for swipe multi-select
local function baseAtScreen(pos: Vector2): number?
	if not BattleState.current then
		return nil
	end
	local ray = camera:ScreenPointToRay(pos.X, pos.Y)
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil
	end
	local t = (Config.MapY - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return nil
	end
	local p = ray.Origin + ray.Direction * t
	local r2 = (Bases.BASE_SIZE * Theme.VIS / 2 + 0.2) ^ 2
	for i, r in BattleState.current.regions do
		if (r.x - p.X) ^ 2 + (r.z - p.Z) ^ 2 < r2 then
			return i
		end
	end
	return nil
end

-- target base for a send: only a base whose centre is within TARGET_RADIUS of the pointer counts
local TARGET_RADIUS = 3.2 -- studs from the base centre (the base circle itself is 2.1)
local function targetAtScreen(pos: Vector2): number?
	if not BattleState.current then
		return nil
	end
	local ray = camera:ScreenPointToRay(pos.X, pos.Y)
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil
	end
	local t = (Config.MapY - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return nil
	end
	local p = ray.Origin + ray.Direction * t
	BattleState.pointerWorld = p
	-- reach: at least TARGET_RADIUS studs, and on touch at least a fingertip (about 52 screen px) wide
	local dist = math.max(1, camera.CFrame.Position.Y - Config.MapY)
	local studsPerPx = 2 * dist * math.tan(math.rad(camera.FieldOfView) / 2) / math.max(camera.ViewportSize.Y, 1)
	local reach = math.max(TARGET_RADIUS * Theme.VIS, (if UI.touch then 38 else 24) * studsPerPx)
	UI.pickRadius = reach
	local best, bestD = nil, reach ^ 2
	for i, r in BattleState.current.regions do
		local d = (r.x - p.X) ^ 2 + (r.z - p.Z) ^ 2
		if d < bestD then
			best, bestD = i, d
		end
	end
	return best
end

local function isMine(id: number?): boolean
	return id ~= nil and BattleState.current ~= nil and BattleState.current.regions[id].owner == BattleState.current.you
end

local function sendTo(target: number)
	local senders = {}
	for _, id in BattleState.selected do
		if id ~= target and isMine(id) then
			senders[#senders + 1] = id
		end
	end
	if #senders > 0 then
		Remotes.Send:FireServer(senders, target, 1)
		BattleHud.hint.Visible = false
		UI.Tut.sent()
		task.spawn(function() -- 3 soft shots as your troops leave the base
			for _ = 1, 3 do
				UI.sfx("hit", 0.9 + math.random() * 0.2)
				task.wait(0.09)
			end
		end)
	end
end

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- one set of pointer handlers for mouse, touch and the gamepad crosshair (positions in GUI-inset screen space)
function DragToAttack.pointerDown(pos: Vector2)
	BattleState.pressPos = pos
	BattleState.pressRegion = DragToAttack.regionAtScreen(BattleState.pressPos)
	BattleState.hoverRegion = BattleState.pressRegion
	BattleState.moved = false
	if BattleState.inputMode ~= "sticky" then
		Selection.clearSelection()
		if BattleState.pressRegion and isMine(BattleState.pressRegion) then
			Selection.addSel(BattleState.pressRegion)
			BattleState.inputMode = "drag"
		else
			BattleState.inputMode = "none"
		end
	end
end
function DragToAttack.pointerMove(pos: Vector2)
	if not BattleState.moved and (pos - BattleState.pressPos).Magnitude > 10 then
		BattleState.moved = true
		if BattleState.inputMode == "sticky" then
			if
				BattleState.pressRegion
				and isMine(BattleState.pressRegion)
				and not BattleState.isSelected[BattleState.pressRegion]
			then
				Selection.clearSelection()
				Selection.addSel(BattleState.pressRegion)
			end
			BattleState.inputMode = "drag"
		end
	end
	BattleState.hoverRegion = targetAtScreen(pos)
	-- joining your own bases needs the finger right over the base (exact), unlike picking a target
	local overBase = if BattleState.inputMode == "drag" then baseAtScreen(pos) else nil
	if overBase and isMine(overBase) then
		Selection.addSel(overBase) -- swiping across your own city halls adds them (not the whole state)
	end
end
function DragToAttack.pointerUp(pos: Vector2)
	if not BattleState.current then
		return
	end
	local target = targetAtScreen(pos)
	if BattleState.inputMode == "drag" then
		if not BattleState.moved then
			BattleState.inputMode = "sticky" -- tap own base: keep it selected, tap a target next
			return
		end
		if target then
			sendTo(target)
		end
		Selection.clearSelection()
		BattleState.inputMode = "none"
	elseif BattleState.inputMode == "sticky" then
		if target and not BattleState.isSelected[target] then
			sendTo(target)
		end
		Selection.clearSelection()
		BattleState.inputMode = "none"
	end
	BattleState.hoverRegion = nil
end

UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
	if
		gp
		or not BattleState.current
		or ResultScreen.result.Visible
		or not isPointer(input)
		or BattleState.activeInput
	then
		return
	end
	BattleState.activeInput = input
	UI.touch = input.UserInputType == Enum.UserInputType.Touch
	DragToAttack.pointerDown(Vector2.new(input.Position.X, input.Position.Y))
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if not BattleState.current or not BattleState.activeInput or BattleState.activeInput == BattleState.PAD_INPUT then
		return
	end
	local isMove = input == BattleState.activeInput
		or (
			BattleState.activeInput.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		)
	if not isMove then
		return
	end
	DragToAttack.pointerMove(Vector2.new(input.Position.X, input.Position.Y))
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input ~= BattleState.activeInput then
		return
	end
	BattleState.activeInput = nil
	if not BattleState.current then
		return
	end
	DragToAttack.pointerUp(Vector2.new(input.Position.X, input.Position.Y))
end)

return DragToAttack
