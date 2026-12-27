--!strict
-- LobbyHud: party panel, invite popups, Invite Friends, toasts. Scale-based (phones).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil -- gas station server: the lobby scripts only run in the lobby
end

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("LobbyState") :: RemoteEvent
local NotifyRemote = Remotes:WaitForChild("Notify") :: RemoteEvent
local PartyRemote = Remotes:WaitForChild("PartyAction") :: RemoteEvent

local player = Players.LocalPlayer
local myId = tostring(player.UserId)

local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(90, 200, 110)
local PANEL = Color3.fromRGB(20, 24, 30)

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function text(props: { [string]: any }, parent: Instance, maxSize: number?): TextLabel
	local l = make(
		"TextLabel",
		{ BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextScaled = true, TextStrokeTransparency = 0.4 },
		parent
	)
	for k, v in props do
		(l :: any)[k] = v
	end
	make("UITextSizeConstraint", { MaxTextSize = maxSize or 28 }, l)
	return l
end

local function button(label: string, color: Color3, parent: Instance): TextButton
	local b = make(
		"TextButton",
		{ Text = label, Font = FONT, TextScaled = true, TextColor3 = WHITE, BackgroundColor3 = color },
		parent
	)
	make("UICorner", { CornerRadius = UDim.new(0.25, 0) }, b)
	make("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	make("UITextSizeConstraint", { MaxTextSize = 24 }, b)
	make("UIPadding", { PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0) }, b)
	return b
end

local gui = make(
	"ScreenGui",
	{ Name = "LobbyHUD", ResetOnSpawn = false, IgnoreGuiInset = true },
	player:WaitForChild("PlayerGui")
)

-- bottom corners: Party (left) and Invite Friends (right)
local partyBtn = button("👥 PARTY", Color3.fromRGB(70, 110, 200), gui)
partyBtn.AnchorPoint = Vector2.new(0, 1)
partyBtn.Position = UDim2.fromScale(0.02, 0.96)
partyBtn.Size = UDim2.fromScale(0.2, 0.08)

local friendsBtn = button("✉ INVITE FRIENDS", GREEN, gui)
friendsBtn.AnchorPoint = Vector2.new(1, 1)
friendsBtn.Position = UDim2.fromScale(0.98, 0.96)
friendsBtn.Size = UDim2.fromScale(0.24, 0.08)

friendsBtn.Activated:Connect(function()
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and can then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end
end)

-- party panel
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0.02, 0.86),
	Size = UDim2.fromScale(0.36, 0.6),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.05,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0.04, 0) }, panel)
make("UISizeConstraint", { MinSize = Vector2.new(260, 260) }, panel)

local partyTitle =
	text({ Position = UDim2.fromScale(0.05, 0.02), Size = UDim2.fromScale(0.9, 0.08), Text = "YOUR PARTY" }, panel)
local memberList = text({
	Position = UDim2.fromScale(0.05, 0.11),
	Size = UDim2.fromScale(0.9, 0.2),
	TextScaled = false,
	TextSize = 18,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
}, panel)
local startBtn = button("▶ START SHIFT", Color3.fromRGB(200, 120, 40), panel)
startBtn.Position = UDim2.fromScale(0.05, 0.32)
startBtn.Size = UDim2.fromScale(0.43, 0.09)
local leaveBtn = button("LEAVE", Color3.fromRGB(170, 60, 60), panel)
leaveBtn.Position = UDim2.fromScale(0.52, 0.32)
leaveBtn.Size = UDim2.fromScale(0.43, 0.09)
text(
	{ Position = UDim2.fromScale(0.05, 0.43), Size = UDim2.fromScale(0.9, 0.07), Text = "PLAYERS IN LOBBY" },
	panel,
	20
)
local others = make("ScrollingFrame", {
	Position = UDim2.fromScale(0.05, 0.51),
	Size = UDim2.fromScale(0.9, 0.46),
	BackgroundTransparency = 1,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 5,
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 6) }, others)

partyBtn.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
startBtn.Activated:Connect(function()
	PartyRemote:FireServer({ op = "start" })
end)
leaveBtn.Activated:Connect(function()
	PartyRemote:FireServer({ op = "leave" })
end)

-- incoming invite popup (top-centre)
local invitePop = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.03),
	Size = UDim2.fromScale(0.42, 0.11),
	BackgroundColor3 = PANEL,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0.15, 0) }, invitePop)
local inviteText =
	text({ Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.92, 0.4), Text = "" }, invitePop, 22)
local acceptBtn = button("JOIN", GREEN, invitePop)
acceptBtn.Position = UDim2.fromScale(0.08, 0.52)
acceptBtn.Size = UDim2.fromScale(0.38, 0.4)
local declineBtn = button("NO", Color3.fromRGB(170, 60, 60), invitePop)
declineBtn.Position = UDim2.fromScale(0.54, 0.52)
declineBtn.Size = UDim2.fromScale(0.38, 0.4)
local currentInviteFrom: string? = nil

acceptBtn.Activated:Connect(function()
	if currentInviteFrom then
		PartyRemote:FireServer({ op = "accept", target = currentInviteFrom })
		invitePop.Visible = false
	end
end)
declineBtn.Activated:Connect(function()
	if currentInviteFrom then
		PartyRemote:FireServer({ op = "decline", target = currentInviteFrom })
		invitePop.Visible = false
	end
end)

-- toasts (left, above the party button)
local toasts = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.16),
	Size = UDim2.fromScale(0.5, 0.25),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0.02, 0), HorizontalAlignment = Enum.HorizontalAlignment.Center }, toasts)

NotifyRemote.OnClientEvent:Connect(function(msg: string, kind: string)
	local color = if kind == "warn"
		then Color3.fromRGB(255, 160, 80)
		elseif kind == "ok" then Color3.fromRGB(120, 255, 140)
		else WHITE
	local l = text({ Size = UDim2.fromScale(1, 0.2), Text = msg, TextColor3 = color }, toasts, 24)
	task.delay(3.5, function()
		local tw = TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		l:Destroy()
	end)
end)

-- state
local lastOthersKey = ""

StateRemote.OnClientEvent:Connect(function(s: { [string]: any })
	local names = {}
	for _, m in s.members do
		table.insert(
			names,
			(if m.id == s.leader then "👑 " else "• ") .. m.name .. (if m.id == myId then " (you)" else "")
		)
	end
	local inParty = #s.members > 1
	partyTitle.Text = string.format("YOUR PARTY  %d/%d", #s.members, s.crewSize)
	memberList.Text = if inParty
		then table.concat(names, "\n")
		else "Solo — invite players below,\nor use INVITE FRIENDS."
	local amLeader = s.leader == myId
	startBtn.Visible = amLeader
	leaveBtn.Visible = inParty
	partyBtn.Text = if inParty then string.format("👥 PARTY %d/%d", #s.members, s.crewSize) else "👥 PARTY"

	-- rebuild the lobby list only when it changed (keeps buttons tappable)
	local key = ""
	for _, o in s.others do
		key ..= o.id .. (if o.inMyParty then "+" else "-")
	end
	key ..= if amLeader then "L" else "M"
	if key ~= lastOthersKey then
		lastOthersKey = key
		for _, c in others:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for _, o in s.others do
			local row = make("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, others)
			text({ Size = UDim2.fromScale(0.6, 1), Text = o.name, TextXAlignment = Enum.TextXAlignment.Left }, row, 20)
			if o.inMyParty then
				text(
					{
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.fromScale(1, 0),
						Size = UDim2.fromScale(0.36, 1),
						Text = "in party",
					},
					row,
					18
				)
			elseif amLeader and #s.members < s.crewSize then
				local inv = button("INVITE", Color3.fromRGB(70, 110, 200), row)
				inv.AnchorPoint = Vector2.new(1, 0)
				inv.Position = UDim2.fromScale(1, 0.05)
				inv.Size = UDim2.fromScale(0.36, 0.9)
				inv.Activated:Connect(function()
					PartyRemote:FireServer({ op = "invite", target = o.id })
				end)
			end
		end
	end

	-- show the newest pending invite
	local inv = s.invites[#s.invites]
	if inv then
		if currentInviteFrom ~= inv.id or not invitePop.Visible then
			currentInviteFrom = inv.id
			inviteText.Text = inv.name .. " invited you to their party"
			invitePop.Visible = true
		end
	else
		invitePop.Visible = false
		currentInviteFrom = nil
	end
end)

return nil
