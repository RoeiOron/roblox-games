--!strict
-- The card reveal after a pack is opened.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.settings)

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MyProfile = require(script.Parent.MyProfile)

local PackOpening = {}

PackOpening.packQueue = {} :: { any }
PackOpening.packPop = Widgets.new(
	"Frame",
	{
		Visible = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 24, 36),
		BackgroundTransparency = 0.08,
		Parent = Screen.uiRoot,
	}
)
local packTitle = Widgets.label(
	{
		Text = "",
		Size = UDim2.new(0.8, 0, 0, 44),
		Position = UDim2.new(0.5, 0, 0.14, 0),
		AnchorPoint = Widgets.CENTER,
		Parent = PackOpening.packPop,
	},
	Theme.BLACK
)
local packRow = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(0.95, 0, 0, 380),
		Position = UDim2.fromScale(0.5, 0.47),
		AnchorPoint = Widgets.CENTER,
		BackgroundTransparency = 1,
		Parent = PackOpening.packPop,
	}
)
Widgets.new(
	"UIGridLayout",
	{
		CellSize = UDim2.fromOffset(124, 176),
		CellPadding = UDim2.fromOffset(10, 12),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = packRow,
	}
)
local packTokens = Widgets.label(
	{
		Text = "",
		Size = UDim2.new(0.6, 0, 0, 30),
		Position = UDim2.fromScale(0.5, 0.74),
		AnchorPoint = Widgets.CENTER,
		TextColor3 = Color3.fromRGB(205, 160, 255),
		Parent = PackOpening.packPop,
	},
	Theme.BLACK
)
PackOpening.packOk = Widgets.button(
	"OK",
	Theme.GREEN,
	{
		Size = UDim2.fromOffset(220, 60),
		Position = UDim2.fromScale(0.5, 0.87),
		AnchorPoint = Widgets.CENTER,
		Parent = PackOpening.packPop,
	}
)

function PackOpening.showNextPack()
	local res = table.remove(PackOpening.packQueue, 1)
	if not res then
		PackOpening.packPop.Visible = false
		return
	end
	local pk = Config.Pack(res.pack) or (if res.pack == "Starter" then Config.StarterPack else nil)
	packTitle.Text = if pk
		then pk.name
		elseif res.pack == "Mythic" then "LIMITED GENERAL!"
		elseif res.pack == "Gift" then "NEW UNLOCK!"
		else "DAILY OFFER"
	for _, c in packRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	-- the pack appears big, shakes, bursts in a flash, then the cards pop out (offers / mythics: cards straight away)
	packRow.Visible, packTokens.Visible, PackOpening.packOk.Visible = pk == nil, false, pk == nil
	local art = UI.packArt(PackOpening.packPop, pk or Config.Packs[1], 230)
	art.Position = UDim2.fromScale(0.5, 0.48)
	art.AnchorPoint = Widgets.CENTER
	art.Visible = pk ~= nil
	task.spawn(function()
		if not pk then
			art:Destroy()
			return
		end
		task.wait(0.25)
		local drum = UI.sfx("drumroll") -- drum roll while the pack shakes harder and harder
		for k = 1, 22 do
			local a = 3 + k * 0.45
			art.Rotation = if k % 2 == 0 then a else -a
			task.wait(0.06)
		end
		art.Rotation = 0
		if drum then
			drum:Stop()
			drum:Destroy()
		end
		UI.sfx("packopen")
		local grow = Widgets.new("UIScale", { Parent = art })
		TweenService:Create(grow, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 1.4 })
			:Play()
		task.wait(0.22)
		art:Destroy()
		local flash = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Theme.WHITE,
				BorderSizePixel = 0,
				ZIndex = 10,
				Parent = PackOpening.packPop,
			}
		)
		TweenService:Create(flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		task.delay(0.45, function()
			flash:Destroy()
		end)
		packRow.Visible, packTokens.Visible, PackOpening.packOk.Visible = true, res.tokens > 0, true
	end)
	-- one card per item (duplicates add up): picture, name, rarity, NEW! or +n CARDS
	local merged, order = {}, {}
	for _, got in res.cards do
		local m = merged[got.id]
		if not m then
			m = { id = got.id, new = false, n = 0 }
			merged[got.id] = m
			order[#order + 1] = m
		end
		m.new = m.new or got.new
		m.n += got.n or 1
	end
	for i, m in order do
		local it = Config.Item(m.id)
		if it then
			local rc = Config.Rarity[it.rarity]
			local card = Widgets.panel({ LayoutOrder = i, Parent = packRow });
			(card:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = rc;
			(card:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 4
			local sc = Widgets.new("UIScale", { Scale = if pk then 0.1 else 1, Parent = card })
			local pic = Widgets.new(
				"Frame",
				{
					Size = UDim2.new(1, -10, 0, 96),
					Position = UDim2.new(0.5, 0, 0, 6),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundTransparency = 1,
					Parent = card,
				}
			)
			UI.Art.item(pic, m.id, { tint = MyProfile.colorById(MyProfile.profile.Color) })
			Widgets.label(
				{
					Text = it.name,
					Size = UDim2.new(0.92, 0, 0, 20),
					Position = UDim2.new(0.5, 0, 0, 104),
					AnchorPoint = Vector2.new(0.5, 0),
					TextColor3 = Theme.DARK,
					Parent = card,
				},
				nil
			)
			Widgets.label(
				{
					Text = string.upper(it.rarity),
					Size = UDim2.new(0.8, 0, 0, 15),
					Position = UDim2.new(0.5, 0, 0, 126),
					AnchorPoint = Vector2.new(0.5, 0),
					TextColor3 = rc,
					Parent = card,
				},
				nil
			)
			Widgets.label(
				{
					Text = if m.new then "NEW!" else ("+" .. m.n .. " CARD" .. (if m.n > 1 then "S" else "")),
					Size = UDim2.new(0.8, 0, 0, 22),
					Position = UDim2.new(0.5, 0, 1, -6),
					AnchorPoint = Vector2.new(0.5, 1),
					TextColor3 = if m.new then Theme.GREEN else Theme.GREY,
					Parent = card,
				},
				nil
			)
			if pk then
				task.delay(1.15 + 0.12 * i, function() -- after the pack burst
					TweenService
						:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
						:Play()
				end)
			end
		end
	end
	packTokens.Text = "+" .. res.tokens .. " UPGRADE TOKENS"
	if res.pack == "Gift" then -- level gift: say what it does
		local it = Config.Item(res.cards[1].id)
		packTokens.Text = if it then string.upper(it.desc) else ""
		packTokens.Visible = true
	end
	PackOpening.packPop.Visible = true
end
PackOpening.packOk.Activated:Connect(PackOpening.showNextPack)
Remotes.Granted.OnClientEvent:Connect(function(what: any) -- free claims / gem buys / Robux gems: a short toast
	if typeof(what) == "table" and what.amount then
		UI.showTip("+" .. tostring(what.amount) .. " " .. string.upper(tostring(what.kind)))
	elseif typeof(what) == "table" and what.kind == "Bundle" then
		UI.showTip("THANK YOU! +" .. tostring(what.gems) .. " GEMS")
	elseif typeof(what) == "table" and (what.kind == "Pic" or what.kind == "PicBought") then
		local info = Config.PicInfo(what.id)
		UI.showTip(
			(if what.kind == "Pic" then "NEW PROFILE PIC: " else "NOW USING: ") .. (if info then info.name else "")
		)
	end
end)
UI.queuePack = function(res: any) -- (also used by the lucky wheel after it stops)
	table.insert(PackOpening.packQueue, res)
	if not PackOpening.packPop.Visible then
		PackOpening.showNextPack()
	end
end
Remotes.PackOpened.OnClientEvent:Connect(function(res: any)
	UI.queuePack(res)
end)

return PackOpening
