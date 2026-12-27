--!strict
-- What the ragdoll files share.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local RagdollState: any = {}

RagdollState.api = nil :: any

RagdollState.active = {}
RagdollState.lastAct = {} -- [Player] = { Self = t, Punch = t, Landed = t, Grab = t, PvP = t }
RagdollState.history = {} -- [Player] = { {t, y}, ... } the last ~14 s of heights (for checking "Landed")
RagdollState.grabs = {} -- [Player] = { dummy, part, point, beam, ik }
RagdollState.lastRelease = setmetatable({}, { __mode = "k" }) -- [dummy] = { player, t } (slams after you let go)
RagdollState.stun = {} -- [Model] = { v = number, t = os.clock() }
RagdollState.dummies = {} -- list of dummy models
RagdollState.idleTracks = setmetatable({}, { __mode = "k" }) -- [dummy] = its idle AnimationTrack
RagdollState.tracks = setmetatable({}, { __mode = "k" }) -- [model] = { [animKey] = AnimationTrack }

RagdollState.wtCenter = Vector3.zero
RagdollState.groundY = 0.4
-- punch test: fewer dummies, and only "Punch" is accepted
RagdollState.DUMMY_COUNT = RC.Lite and RC.LiteDummies or RC.Dummies.Count

return RagdollState
