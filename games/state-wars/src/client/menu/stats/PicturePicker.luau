--!strict
-- Choosing and buying a profile picture.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(ReplicatedStorage.Shared.settings)

local StatsBasics = require(script.Parent.StatsBasics)

local PicturePicker = {}

function PicturePicker.popupGui(name: string, order: number): ScreenGui
	return StatsBasics.new(
		"ScreenGui",
		{
			Name = name,
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = order,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = StatsBasics.me:WaitForChild("PlayerGui"),
		}
	)
end

local function fillPicker(sc: ScrollingFrame)
	for _, ch in sc:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	local p = StatsBasics.ctx.profile()
	local cur = p.Pic or ""
	local order = 0
	local function head(t: string, sub: string)
		order += 1
		local h = StatsBasics.new(
			"Frame",
			{ LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = sc }
		)
		StatsBasics.text(
			{
				Text = t,
				Size = UDim2.new(0.5, 0, 0, 22),
				Position = UDim2.new(0, 6, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = StatsBasics.DARK,
				Parent = h,
			},
			nil
		)
		StatsBasics.text(
			{
				Text = sub,
				Size = UDim2.new(0.48, 0, 0, 14),
				Position = UDim2.new(1, -6, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = StatsBasics.MUTED,
				Font = Enum.Font.GothamBold,
				Parent = h,
			},
			nil
		)
	end
	local function grid(): Frame
		order += 1
		local g = StatsBasics.new(
			"Frame",
			{
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = sc,
			}
		)
		StatsBasics.new(
			"UIGridLayout",
			{
				CellSize = UDim2.fromOffset(100, 136),
				CellPadding = UDim2.fromOffset(8, 8),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = g,
			}
		)
		return g
	end
	local function cell(
		g: Frame,
		i: number,
		id: string,
		name: string,
		line: string,
		owned: boolean,
		lineCol: Color3?,
		onTap: (() -> ())?
	)
		local using = cur == id
		local c = StatsBasics.new(
			"TextButton",
			{ Text = "", LayoutOrder = i, AutoButtonColor = true, BackgroundColor3 = StatsBasics.WHITE, Parent = g }
		)
		StatsBasics.corner(c, 12)
		StatsBasics.new(
			"UIStroke",
			{
				Thickness = if using then 3 else 2,
				Color = if using then StatsBasics.GREEN else StatsBasics.LINE,
				Parent = c,
			}
		)
		local b =
			StatsBasics.bubble(c, UDim2.fromOffset(70, 70), UDim2.new(0.5, 0, 0, 42), id, StatsBasics.me.UserId, nil)
		if not owned then -- locked: the picture stays visible but washed out (a tease), small lock in the corner
			local fade = StatsBasics.new(
				"Frame",
				{
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = StatsBasics.WHITE,
					BackgroundTransparency = 0.4,
					ZIndex = 3,
					Parent = b,
				}
			)
			StatsBasics.corner(fade)
			local badge = StatsBasics.new(
				"Frame",
				{
					Size = UDim2.fromOffset(24, 24),
					Position = UDim2.new(1, 2, 1, 2),
					AnchorPoint = Vector2.new(1, 1),
					BackgroundColor3 = StatsBasics.WHITE,
					ZIndex = 4,
					Parent = b,
				}
			)
			StatsBasics.corner(badge)
			StatsBasics.new("UIStroke", { Thickness = 2, Color = StatsBasics.LINE, Parent = badge })
			StatsBasics.text(
				{
					Text = "🔒",
					Size = UDim2.fromScale(0.7, 0.7),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = StatsBasics.CENTER,
					ZIndex = 5,
					Parent = badge,
				},
				nil
			)
		end
		StatsBasics.text(
			{
				Text = name,
				Size = UDim2.new(0.94, 0, 0, 15),
				Position = UDim2.new(0.5, 0, 0, 82),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = StatsBasics.DARK,
				Parent = c,
			},
			nil
		)
		StatsBasics.text(
			{
				Text = if using then "USING" else line,
				Size = UDim2.new(0.94, 0, 0, 26),
				Position = UDim2.new(0.5, 0, 1, -6),
				AnchorPoint = Vector2.new(0.5, 1),
				TextColor3 = if using then StatsBasics.GREEN else (lineCol or StatsBasics.MUTED),
				Font = Enum.Font.GothamBold,
				TextWrapped = true,
				Parent = c,
			},
			nil
		)
		c.Activated:Connect(function()
			if using then
				return
			end
			if owned then
				StatsBasics.ctx.R.SetPic:FireServer(id)
			elseif onTap then
				onTap()
			end
		end)
	end
	head("YOU", "your Roblox avatar")
	local g0 = grid()
	cell(g0, 1, "", "ROBLOX AVATAR", "TAP TO USE", true)
	head("PLAIN COLOURS", "free · your avatar on a colour")
	local gp = grid()
	for i, e in Config.Pics.Plain do
		cell(gp, i, e.id, e.name, "TAP TO USE", true)
	end
	head("GENERALS", "unlock the general to get its picture")
	local g1 = grid()
	for i, e in Config.Pics.General do
		local info = Config.PicInfo(e.id)
		local owned = Config.PicOwned(p, e.id)
		cell(
			g1,
			i,
			e.id,
			string.upper(info.name),
			if owned then "TAP TO USE" else string.upper(info.rarity),
			owned,
			Config.Rarity[info.rarity],
			function()
				StatsBasics.tip("FIND " .. string.upper(info.name) .. " IN SQUAD PACKS")
			end
		)
	end
	head("ACHIEVEMENTS", "earn them by playing")
	local g2 = grid()
	for i, a in Config.Pics.Ach do
		local owned = Config.PicOwned(p, a.id)
		cell(g2, i, a.id, a.name, if owned then "TAP TO USE" else a.how, owned, nil, function()
			StatsBasics.tip(string.upper(a.how))
		end)
	end
	head("ANIMALS", "buy them here or in the shop")
	local g3 = grid()
	for i, a in Config.Pics.Animals do
		local owned = Config.PicOwned(p, a.id)
		local price = if a.robux then ("R$ " .. a.robux) else ("💎 " .. a.gems)
		cell(
			g3,
			i,
			a.id,
			a.name,
			if owned then "TAP TO USE" else price,
			owned,
			if a.robux then StatsBasics.GREEN else StatsBasics.BLUE,
			function()
				PicturePicker.buyPic(a)
			end
		)
	end
end

function PicturePicker.buyPic(a: any)
	local p = StatsBasics.ctx.profile()
	if (p.Pics or {})[a.id] then
		return
	end
	if a.robux then
		MarketplaceService:PromptProductPurchase(StatsBasics.me, a.product)
	elseif (p.Gems or 0) >= a.gems then
		StatsBasics.ctx.R.BuyPic:FireServer(a.id)
	else
		StatsBasics.tip("NOT ENOUGH GEMS")
	end
end

function PicturePicker.openPicker()
	if StatsBasics.pickerGui then
		StatsBasics.pickerGui:Destroy()
	end
	local gui = PicturePicker.popupGui("PicPicker", 30)
	StatsBasics.pickerGui = gui
	local dim = StatsBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(20, 24, 36),
			BackgroundTransparency = 0.45,
			Parent = gui,
		}
	)
	local box = StatsBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(0.94, 0, 0.84, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = StatsBasics.CENTER,
			BackgroundColor3 = Color3.fromRGB(226, 247, 239),
			Parent = gui,
		}
	)
	StatsBasics.corner(box, 18)
	StatsBasics.new("UISizeConstraint", { MaxSize = Vector2.new(580, 760), Parent = box })
	StatsBasics.text(
		{
			Text = "PROFILE PICTURE",
			Size = UDim2.new(0.7, 0, 0, 30),
			Position = UDim2.new(0.5, 0, 0, 12),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = StatsBasics.DARK,
			Parent = box,
		},
		nil
	)
	local x = StatsBasics.btn(
		"X",
		Color3.fromRGB(226, 85, 85),
		{
			Size = UDim2.fromOffset(36, 36),
			Position = UDim2.new(1, -10, 0, 10),
			AnchorPoint = Vector2.new(1, 0),
			Parent = box,
		}
	)
	local sc = StatsBasics.new(
		"ScrollingFrame",
		{
			Size = UDim2.new(1, -16, 1, -60),
			Position = UDim2.new(0.5, 0, 0, 52),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 5,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = box,
		}
	)
	StatsBasics.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = sc })
	local function close()
		if StatsBasics.pickerGui == gui then
			StatsBasics.pickerGui = nil
		end
		gui:Destroy()
	end
	dim.Activated:Connect(close)
	x.Activated:Connect(close)
	fillPicker(sc)
	local conn: RBXScriptConnection
	conn = StatsBasics.ctx.R.Profile.OnClientEvent:Connect(function()
		if not gui.Parent then
			conn:Disconnect()
			return
		end
		task.defer(function()
			if gui.Parent then
				fillPicker(sc)
			end
		end)
	end)
end

return PicturePicker
