--!strict
-- Matchmaker: Quick Match bus, Solo/Party pad, in-lobby parties, teleports.
-- Every group goes to its own RESERVED station server, so nobody can join a
-- shift that is already running. The group's host (first rider / party leader)
-- is passed in teleport data; that player's station loads and saves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil -- gas station server: the lobby scripts only run in the lobby
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local LobbyConfig = require(ReplicatedStorage.Shared.settings.Lobby) :: any
local PartyLogic = require(script.Parent.PartyLogic)
local LobbyBuilder = require(script.Parent.LobbyBuilder)
local Funnel = require(script.Parent.Parent.analytics.Funnel)
-- analytics funnel step 1: joined the lobby
for _, p in Players:GetPlayers() do
	Funnel.step(p, "lobby")
end
Players.PlayerAdded:Connect(function(p)
	Funnel.step(p, "lobby")
end)

-- Remotes
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end
local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r :: RemoteEvent
end
local StateRemote = remote("LobbyState") -- server -> client
local NotifyRemote = remote("Notify") -- server -> client: (text, kind)
local PartyRemote = remote("PartyAction") -- client -> server: { op, target? }

local lobby = LobbyBuilder.build()
local parties = PartyLogic.new(LobbyConfig.CrewSize, LobbyConfig.InviteTtl)
local lastRequest: { [Player]: number } = {}
local lastPadWarn: { [Player]: number } = {}

local function idOf(p: Player): string
	return tostring(p.UserId)
end

local function playerById(id: string): Player?
	return Players:GetPlayerByUserId(tonumber(id) or 0)
end

local function notify(plr: Player, text: string, kind: string?)
	NotifyRemote:FireClient(plr, text, kind or "info")
end

local function inZone(plr: Player, zone: BasePart): boolean
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local function inside(box: BasePart): boolean
		-- the queue zones are big spheres now
		if box:IsA("Part") and box.Shape == Enum.PartType.Ball then
			return (root.Position - box.Position).Magnitude <= box.Size.X / 2
		end
		local rel = box.CFrame:PointToObjectSpace(root.Position)
		local half = box.Size / 2
		return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y + 3 and math.abs(rel.Z) <= half.Z
	end
	if inside(zone) then
		return true
	end
	-- the pad booths (stalls) behind each pad count too: invisible "BoothZone" boxes parented to the zone
	for _, c in zone:GetChildren() do
		if c:IsA("BasePart") and c.Name == "BoothZone" and inside(c) then
			return true
		end
	end
	return false
end

-- Teleport

local function launch(group: { Player }, host: Player, mode: string)
	for _, p in group do
		if p:GetAttribute("Teleporting") then
			return
		end
	end
	if RunService:IsStudio() then
		for _, p in group do
			notify(
				p,
				"Studio: set the workspace attribute StudioMode to Game and press Play to test the station.",
				"warn"
			)
		end
		return
	end
	-- the station lives in this same place: a reserved server of it runs in Game mode
	local placeId = if LobbyConfig.StationPlaceId ~= 0 then LobbyConfig.StationPlaceId else game.PlaceId
	for _, p in group do
		p:SetAttribute("Teleporting", true)
		notify(p, "Heading to the station...", "ok")
	end
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = true -- private shift: no mid-game joiners
	options:SetTeleportData({ hostId = host.UserId, mode = mode })
	local ok, err = pcall(function()
		return TeleportService:TeleportAsync(placeId, group, options)
	end)
	if ok then
		local ids = {}
		for _, p in group do
			table.insert(ids, idOf(p))
		end
		parties:disband(ids)
	else
		warn("[Lobby] teleport failed:", err)
		for _, p in group do
			p:SetAttribute("Teleporting", nil)
			notify(p, "Teleport failed — try again.", "warn")
		end
	end
end

TeleportService.TeleportInitFailed:Connect(function(plr, _result, msg)
	plr:SetAttribute("Teleporting", nil)
	notify(plr, "Teleport failed: " .. tostring(msg), "warn")
end)

local function groupPlayers(leader: Player): { Player }
	local out = {}
	for _, id in parties:group(idOf(leader)) do
		local p = playerById(id)
		if p then
			table.insert(out, p)
		end
	end
	return out
end

-- Auto-start (LobbyIntro): a new player who just watched the intro gets a visible countdown, then a solo station
local AUTO_SECS = 5 -- how long the on-screen "launching your game" countdown runs
local AutoCancelRemote = remote("AutoStartCancel") -- client -> server: the player pressed CANCEL
local function clearAuto(plr: Player)
	plr:SetAttribute("AutoStartAt", nil)
end
local function watchAuto(plr: Player)
	-- LobbyIntro sets AutoStartSolo -> we start a visible countdown (attribute AutoStartAt = server time of launch)
	plr:GetAttributeChangedSignal("AutoStartSolo"):Connect(function()
		if plr:GetAttribute("AutoStartSolo") ~= true then
			return
		end
		plr:SetAttribute("AutoStartSolo", nil)
		if not plr.Parent or plr:GetAttribute("Teleporting") or parties:partyOf(idOf(plr)) then
			return
		end
		local at = workspace:GetServerTimeNow() + AUTO_SECS
		plr:SetAttribute("AutoStartAt", at)
		task.delay(AUTO_SECS, function()
			if not plr.Parent or plr:GetAttribute("AutoStartAt") ~= at then
				return -- cancelled, or replaced by a newer countdown
			end
			clearAuto(plr)
			if not plr:GetAttribute("Teleporting") and not parties:partyOf(idOf(plr)) then
				Funnel.event(plr, "AutoStartLaunch")
				task.spawn(launch, { plr }, plr, "solo")
			end
		end)
	end)
	-- any other way into a game (pad, party) ends the countdown
	plr:GetAttributeChangedSignal("Teleporting"):Connect(function()
		if plr:GetAttribute("Teleporting") then
			clearAuto(plr)
		end
	end)
end
AutoCancelRemote.OnServerEvent:Connect(function(plr)
	if plr:GetAttribute("AutoStartAt") ~= nil then
		clearAuto(plr)
		Funnel.event(plr, "AutoStartCancelled")
	end
end)
for _, p in Players:GetPlayers() do
	watchAuto(p)
end
Players.PlayerAdded:Connect(watchAuto)

-- Party requests

PartyRemote.OnServerEvent:Connect(function(plr, req)
	local t = os.clock()
	if t - (lastRequest[plr] or 0) < 0.3 then
		return
	end
	lastRequest[plr] = t
	if type(req) ~= "table" or type(req.op) ~= "string" then
		return
	end
	local me = idOf(plr)
	local target = if type(req.target) == "string" and #req.target <= 20 then req.target else nil
	local now = os.clock()

	if req.op == "invite" and target then
		local other = playerById(target)
		if not other then
			return
		end
		local ok, why = parties:invite(me, target, now)
		if ok then
			notify(plr, "Invite sent to " .. other.DisplayName, "ok")
			notify(other, plr.DisplayName .. " invited you to their party", "invite")
		else
			notify(plr, why or "Can't invite", "warn")
		end
	elseif req.op == "accept" and target then
		local ok, why = parties:accept(me, target, now)
		local leader = playerById(target)
		if ok and leader then
			for _, p in groupPlayers(leader) do
				notify(p, plr.DisplayName .. " joined the party", "ok")
			end
		else
			notify(plr, why or "Can't join", "warn")
		end
	elseif req.op == "decline" and target then
		parties:decline(me, target)
	elseif req.op == "leave" then
		parties:leave(me)
		notify(plr, "You left the party", "info")
	elseif req.op == "start" then
		if not parties:isLeaderOrSolo(me) then
			notify(plr, "Only the party leader can start", "warn")
			return
		end
		launch(groupPlayers(plr), plr, if parties:partyOf(me) then "party" else "solo")
	end
end)

local lastInBus: { [Player]: number } = {} -- os.clock() a rider was last inside the Quick Match stall
Players.PlayerRemoving:Connect(function(plr)
	parties:forget(idOf(plr))
	lastRequest[plr] = nil
	lastPadWarn[plr] = nil
	lastInBus[plr] = nil
end)

-- Pads

local busRiders: { Player } = {} -- in boarding order
local busDeparts: number? = nil
local soloSince: { [Player]: number } = {}

local function padWarn(plr: Player, text: string)
	local t = os.clock()
	if t - (lastPadWarn[plr] or 0) > 4 then
		lastPadWarn[plr] = t
		notify(plr, text, "warn")
	end
end

local function updatePads()
	local now = os.clock()

	-- bus: solo players only (parties use the Party Start pad / button)
	local present: { [Player]: boolean } = {}
	for _, plr in Players:GetPlayers() do
		if not plr:GetAttribute("Teleporting") and inZone(plr, lobby.bus.zone) then
			if parties:partyOf(idOf(plr)) then
				padWarn(plr, "You're in a party — use the green SOLO / PARTY START pad")
			else
				present[plr] = true
			end
		end
	end
	-- stepping out of the stall no longer drops you at once: you keep your spot for QueueLeaveGrace seconds
	for plr in present do
		lastInBus[plr] = now
	end
	for i = #busRiders, 1, -1 do
		local r = busRiders[i]
		if not present[r] then
			local away = now - (lastInBus[r] or 0)
			if
				r.Parent == nil
				or r:GetAttribute("Teleporting")
				or parties:partyOf(idOf(r))
				or away > LobbyConfig.QueueLeaveGrace
			then
				table.remove(busRiders, i)
				lastInBus[r] = nil
				if r.Parent ~= nil and not r:GetAttribute("Teleporting") then
					notify(r, "You left the Quick Match queue", "info")
				end
			else
				padWarn(
					r,
					string.format(
						"Step back into the stall within %ds to keep your Quick Match spot",
						math.ceil(LobbyConfig.QueueLeaveGrace - away)
					)
				)
			end
		end
	end
	for plr in present do
		if not table.find(busRiders, plr) and #busRiders < LobbyConfig.CrewSize then
			table.insert(busRiders, plr)
		end
	end
	if #busRiders == 0 then
		busDeparts = nil
	else
		busDeparts = busDeparts or (now + LobbyConfig.BusCountdown)
		if #busRiders >= LobbyConfig.CrewSize then
			busDeparts = math.min(busDeparts :: number, now + LobbyConfig.BusFullCountdown)
		end
	end
	if busDeparts and now >= busDeparts then
		local riders = table.clone(busRiders)
		busRiders, busDeparts = {}, nil
		task.spawn(launch, riders, riders[1], "quick")
	end
	lobby.bus.label.Text = if busDeparts
		then string.format(
			"QUICK MATCH  %d/%d  — leaving in %ds",
			#busRiders,
			LobbyConfig.CrewSize,
			math.ceil(busDeparts - now)
		)
		else "QUICK MATCH  — step in"

	-- solo / party start pad: a solo player or a party leader standing here launches
	local anyone = false
	for _, plr in Players:GetPlayers() do
		if not plr:GetAttribute("Teleporting") and inZone(plr, lobby.solo.zone) then
			anyone = true
			local me = idOf(plr)
			if not parties:isLeaderOrSolo(me) then
				padWarn(plr, "Your party leader starts the shift")
				soloSince[plr] = nil
			else
				soloSince[plr] = soloSince[plr] or now
				if now - (soloSince[plr] :: number) >= LobbyConfig.SoloHoldTime then
					soloSince[plr] = nil
					task.spawn(launch, groupPlayers(plr), plr, if parties:partyOf(me) then "party" else "solo")
				end
			end
		else
			soloSince[plr] = nil
		end
	end
	lobby.solo.label.Text = if anyone then "SOLO / PARTY START — hold still..." else "SOLO / PARTY START"
end

-- State to clients

local function pushState()
	local now = os.clock()
	local all = Players:GetPlayers()
	for _, plr in all do
		local me = idOf(plr)
		local p = parties:partyOf(me)
		local members = {}
		for _, id in parties:group(me) do
			local mp = playerById(id)
			table.insert(members, { id = id, name = if mp then mp.DisplayName else "?" })
		end
		local invites = {}
		for _, from in parties:pendingInvites(me, now) do
			local fp = playerById(from)
			if fp then
				table.insert(invites, { id = from, name = fp.DisplayName })
			end
		end
		local others = {}
		for _, o in all do
			if o ~= plr then
				table.insert(
					others,
					{
						id = idOf(o),
						name = o.DisplayName,
						inMyParty = p ~= nil and table.find(p.members, idOf(o)) ~= nil,
					}
				)
			end
		end
		StateRemote:FireClient(plr, {
			members = members,
			leader = if p then p.leader else me,
			invites = invites,
			others = others,
			crewSize = LobbyConfig.CrewSize,
		})
	end
end

local acc, stateAcc = 0, 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.25 then
		acc = 0
		updatePads()
	end
	stateAcc += dt
	if stateAcc >= 0.5 then
		stateAcc = 0
		pushState()
	end
end)

return nil
