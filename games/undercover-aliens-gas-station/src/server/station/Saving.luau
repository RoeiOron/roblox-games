--!strict
-- Saves the station, one save at a time. The last save lets go of the station, so another server
-- can open it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local DataService = require(script.Parent.Parent.data.StationData)
local Store = require(script.Parent.Parent.store.Store)
local CrewProgress = require(script.Parent.Parent.crew.CrewProgress)

local StationContext = require(script.Parent.StationContext)

local Saving: any = {}

local topStore: OrderedDataStore? = nil
pcall(function()
	topStore = game:GetService("DataStoreService"):GetOrderedDataStore(Config.TopEarnersStore)
end)
local lastTopWrite = 0
local function writeTop(userId: number, earnedCents: number)
	if not topStore or os.clock() - lastTopWrite < 60 then
		return
	end
	lastTopWrite = os.clock()
	local store = topStore :: OrderedDataStore
	task.spawn(function()
		local ok, err = pcall(function()
			store:SetAsync(tostring(userId), math.floor(earnedCents / 100))
		end)
		if not ok then
			warn("[TopEarners] write failed:", err)
		end
	end)
end

CrewProgress.init(Config, StationContext.notify)
local _ = writeTop -- (the board now ranks each player's own earnings: CrewProgress)

-- one save at a time: a save requested while another runs is merged into a follow-up, so writes never
-- queue up or land out of order. release = the last save: it lets go of the station lock.
local saveAgain, releaseNext
Saving.saveBusy, saveAgain, releaseNext = false, false, false
function Saving.save(release: boolean?)
	if release then
		releaseNext = true
	end
	if
		not (StationContext.ownerId and StationContext.state and StationContext.ownerLoadedOk)
		or (StationContext.ownerGone and not releaseNext)
	then
		return
	end
	if Saving.saveBusy then
		saveAgain = true
		return
	end
	Saving.saveBusy = true
	repeat
		saveAgain = false
		local rel = releaseNext
		releaseNext = false
		StationContext.state.pending = Store.pendingItems() -- paid stock that isn't on a shelf yet
		local snapshot = StationContext.state:toSaved()
		StationContext.state.dirty = false
		local ok, lost = DataService.save(StationContext.ownerId :: number, snapshot, rel)
		if lost then
			StationContext.ownerLoadedOk = false
			StationContext.notify(
				nil,
				"This station was opened on another server — progress here is no longer saved.",
				"warn"
			)
		elseif not ok then
			StationContext.state.dirty = true
		end
	until not saveAgain or not StationContext.ownerLoadedOk
	Saving.saveBusy = false
end

return Saving
