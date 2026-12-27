--!strict
-- Controller: the stick moves a crosshair, A drags, X or R1 uses the ability.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MenuFrame = require(script.Parent.Parent.menu.MenuFrame)
local Lobby = require(script.Parent.Parent.menu.Lobby)
local PackOpening = require(script.Parent.Parent.menu.PackOpening)
local BattleHud = require(script.Parent.Parent.battle.BattleHud)
local ResultScreen = require(script.Parent.Parent.battle.ResultScreen)
local BattleState = require(script.Parent.Parent.battle.BattleState)
local Selection = require(script.Parent.Parent.battle.Selection)
local DragToAttack = require(script.Parent.DragToAttack)

local Gamepad = {}

-- B = cancel. Menus use normal gamepad UI selection (D-pad / stick + A).
do
	local padGui = Widgets.new(
		"ScreenGui",
		{
			Name = "PadCursor",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 20,
			Parent = player:WaitForChild("PlayerGui"),
		}
	)
	local cross = Widgets.new(
		"Frame",
		{
			Visible = false,
			Size = UDim2.fromOffset(44, 44),
			AnchorPoint = Widgets.CENTER,
			BackgroundTransparency = 1,
			Parent = padGui,
		}
	)
	local ring = Widgets.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = cross })
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
	Widgets.new("UIStroke", { Thickness = 4, Color = Theme.WHITE, Parent = ring })
	local inner = Widgets.new(
		"UIStroke",
		{
			Thickness = 2,
			Color = Theme.DARK,
			Parent = Widgets.new(
				"Frame",
				{
					Size = UDim2.new(1, -8, 1, -8),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Widgets.CENTER,
					BackgroundTransparency = 1,
					Parent = cross,
				}
			),
		}
	)
	local _ = inner
	local dot = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromOffset(8, 8),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundColor3 = Theme.WHITE,
			Parent = cross,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
	local padHint = Widgets.label(
		{
			Visible = false,
			Text = "(A) hold & drag to attack   (X) hero   (B) cancel",
			Size = UDim2.fromOffset(520, 24),
			Position = UDim2.new(0.5, 0, 1, -150),
			AnchorPoint = Vector2.new(0.5, 1),
			TextColor3 = Theme.DARK,
			Parent = BattleHud.hud,
		},
		nil
	)
	local stick = Vector2.zero
	local padPos: Vector2? = nil -- viewport coordinates
	local usingPad = false
	local function inBattle(): boolean
		return BattleState.current ~= nil and not ResultScreen.result.Visible
	end
	local function screenPos(): Vector2 -- viewport -> GUI-inset coordinates (what ScreenPointToRay expects)
		local inset = GuiService:GetGuiInset()
		return (padPos :: Vector2) - Vector2.new(0, inset.Y)
	end
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = Vector2.new(input.Position.X, -input.Position.Y)
			if stick.Magnitude > 0.2 then
				usingPad = true
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			usingPad = false
			return
		end
		if not string.find(input.UserInputType.Name, "Gamepad") then
			return
		end
		usingPad = true
		if not inBattle() then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonA and not BattleState.activeInput and padPos then
			GuiService.SelectedObject = nil
			BattleState.activeInput = BattleState.PAD_INPUT
			DragToAttack.pointerDown(screenPos())
		elseif input.KeyCode == Enum.KeyCode.ButtonX or input.KeyCode == Enum.KeyCode.ButtonR1 then
			if BattleState.current and BattleState.current.cd <= 0 then
				Remotes.Ability:FireServer()
				UI.Tut.ability()
			end
		elseif input.KeyCode == Enum.KeyCode.ButtonB then
			Selection.clearSelection()
			BattleState.inputMode = "none"
			BattleState.activeInput = nil
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.ButtonA and BattleState.activeInput == BattleState.PAD_INPUT then
			BattleState.activeInput = nil
			if padPos then
				DragToAttack.pointerUp(screenPos())
			end
		end
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		local show = usingPad and inBattle()
		cross.Visible = show
		padHint.Visible = show
		if not show then
			return
		end
		local vp = camera.ViewportSize
		padPos = padPos or vp / 2
		local m = stick.Magnitude
		if m > 0.15 then
			local speed = math.min(vp.X, vp.Y) * 1.3 * (m ^ 1.6) -- gentle near the centre, fast at full tilt
			local p = (padPos :: Vector2) + stick.Unit * speed * dt
			padPos = Vector2.new(math.clamp(p.X, 0, vp.X), math.clamp(p.Y, 0, vp.Y))
		end
		cross.Position = UDim2.fromOffset((padPos :: Vector2).X, (padPos :: Vector2).Y)
		local sp = screenPos()
		if BattleState.activeInput == BattleState.PAD_INPUT then
			DragToAttack.pointerMove(sp)
		else
			BattleState.hoverRegion = nil
			DragToAttack.regionAtScreen(sp) -- keeps pointerWorld under the crosshair
		end
	end)
	-- menus: give the gamepad something selected so A works right away
	local function selectFirst(obj: GuiObject?)
		if obj and UserInputService.GamepadEnabled and usingPad then
			GuiService.SelectedObject = obj
		end
	end
	MenuFrame.menu:GetPropertyChangedSignal("Visible"):Connect(function()
		if MenuFrame.menu.Visible then
			task.defer(selectFirst, Lobby.playBtn)
		end
	end)
	ResultScreen.result:GetPropertyChangedSignal("Visible"):Connect(function()
		if ResultScreen.result.Visible then
			task.defer(selectFirst, ResultScreen.resMain)
		end
	end)
	PackOpening.packPop:GetPropertyChangedSignal("Visible"):Connect(function()
		if PackOpening.packPop.Visible then
			task.defer(selectFirst, PackOpening.packOk)
		end
	end)
	BattleHud.hud:GetPropertyChangedSignal("Visible"):Connect(function()
		if BattleHud.hud.Visible then
			GuiService.SelectedObject = nil
		end
	end)
end

return Gamepad
