--!strict
-- Visuals only: it never touches a window's Content. Runs last (Priority 100) so every controller has
-- already built and sized its window. Look tokens: ShopUiConfig.Themes / Windows. A window that fails
-- to dress keeps its old look (pcall), nothing else is affected.
-- After dressing, one sweep over everything under MainHUD squares the corners (UICorner > ui.Corner is
-- cut down to ui.Corner / ui.ButtonCorner, pills and bars too; real circles such as badges and coin
-- bubbles stay) and gives frame outlines mitered joins. New UICorner / UIStroke instances that appear
-- later are swept the same way.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local WindowStyler = { Priority = 100 }

local CIRCLE_MAX_SIDE = 64 -- a square-ish element up to this size with a 50 % radius is a circle (badge, dot) and stays round
local CIRCLE_ASPECT = 1.35

local function sharpenCorner(corner: UICorner, ui: any)
	local parent = corner.Parent
	if not (parent and parent:IsA("GuiObject")) then
		return
	end
	local radius = corner.CornerRadius
	if radius.Scale == 0 then
		if radius.Offset > ui.Corner then
			corner.CornerRadius = UDim.new(0, if radius.Offset >= 8 then ui.Corner else ui.ButtonCorner)
		end
		return
	end
	local width, height = parent.AbsoluteSize.X, parent.AbsoluteSize.Y
	if width <= 0 or height <= 0 then
		width, height = parent.Size.X.Offset, parent.Size.Y.Offset
	end
	if width <= 0 or height <= 0 then
		return -- shape unknown (hidden, scale sized): leave it
	end
	local minSide = math.min(width, height)
	if radius.Scale >= 0.5 and math.max(width, height) <= minSide * CIRCLE_ASPECT and minSide <= CIRCLE_MAX_SIDE then
		return -- a real circle
	end
	corner.CornerRadius = UDim.new(0, if minSide <= 40 then ui.ButtonCorner else ui.Corner)
end

local function sharpenStroke(stroke: UIStroke)
	local parent = stroke.Parent
	if not parent then
		return
	end
	local isFrame = parent:IsA("Frame")
		or parent:IsA("ImageLabel")
		or parent:IsA("ImageButton")
		or parent:IsA("ScrollingFrame")
		or parent:IsA("ViewportFrame")
	local isBorder = (parent:IsA("TextButton") or parent:IsA("TextLabel"))
		and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Border
	if isFrame or isBorder then
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
	end
end

local function sweep(root: Instance, ui: any)
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("UICorner") then
			sharpenCorner(descendant, ui)
		elseif descendant:IsA("UIStroke") then
			sharpenStroke(descendant)
		end
	end
	root.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("UICorner") then
			task.defer(sharpenCorner, descendant, ui)
		elseif descendant:IsA("UIStroke") then
			task.defer(sharpenStroke, descendant)
		end
	end)
end

function WindowStyler:Init() end

function WindowStyler:Start()
	local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root")
	for name, def in pairs(ShopUiConfig.Windows) do
		local window = root:FindFirstChild("Window_" .. name)
		if window and window:IsA("Frame") then
			local ok, err = pcall(ShopSkin.dress, window, ShopUiConfig.Ui, def)
			if not ok then
				warn(`[WindowStyler] Window_{name}: {err}`)
			end
		end
	end
	local ok, err = pcall(sweep, hud, ShopUiConfig.Ui)
	if not ok then
		warn(`[WindowStyler] sharp sweep: {err}`)
	end
end

return WindowStyler
