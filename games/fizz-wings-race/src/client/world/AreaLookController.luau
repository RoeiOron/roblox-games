--!strict
-- Per-area lighting on the CLIENT (Config.Lighting.Areas).
--   * Outside (lobby, plaza, Sky Meadow) you see the server's Lighting: the daytime recipe (LightingKit / Config.Lighting) or an
--     event's look (Halloween night, EventService).
--   * In a tier hub or one of its levels (by X range, Areas.Worlds) the look blends to a cave preset: a dimmer sun (the cave shell
--     casts no shadows, so the sun lights the inside), a theme-tinted ambient, no haze, a bit more bloom and contrast, so the neon
--     light rows, crystals and pads carry the cave. Leaving the area blends back.
-- LobbyOnly: parts tagged Areas.LobbyOnly.Tag (the Halloween moon) are hidden locally (LocalTransparencyModifier)
-- while you are outside the main lobby (X >= LobbyOnly.MaxX): seen from the launch lane it was a second moon.
-- Every write is local (Lighting changes on a client never replicate). The values the SERVER sets are remembered (property
-- changed signals that this controller did not cause), so an event that starts or ends while you are in a cave is picked up and
-- applied as soon as you leave. Signals are DEFERRED, so "did not cause" = the new value differs from the last value this
-- controller wrote for that key (a flag set around the write is already cleared when the signal runs).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Config: any = require(ReplicatedStorage.Shared.settings)

local AreaLookController = { Priority = 20 }

local A: any = Config.Lighting and Config.Lighting.Areas

local LIGHT_KEYS = {
	"ClockTime",
	"Brightness",
	"Ambient",
	"OutdoorAmbient",
	"ExposureCompensation",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
}
local EFFECT_KEYS: { [string]: { string } } = {
	Atmosphere = { "Density", "Haze", "Glare", "Offset", "Color", "Decay" },
	BloomEffect = { "Intensity", "Threshold", "Size" },
	ColorCorrectionEffect = { "Contrast", "Saturation", "Brightness", "TintColor" },
}

type Values = { [string]: any } -- "Brightness" / "BloomEffect.Intensity" ...

local server: Values = {} -- what the server set (the outdoor look)
local target: Values = {} -- the preset of the area you are in (keys missing = the server's value)
local blend = 0 -- 0 = outdoor (server values), 1 = the area's preset
local want = 0
local areaId: string? = nil
local lastWritten: Values = {} -- what this controller wrote last, per key (to tell its own deferred change signals apart)
local dirty = false -- the server changed a value (or the area changed) while a preset is on
local effects: { [string]: Instance } = {}
local localPlayer = Players.LocalPlayer

local function effectOf(className: string): Instance?
	local e = effects[className]
	if e and e.Parent == Lighting then
		return e
	end
	local found = Lighting:FindFirstChildOfClass(className :: any)
	if found then
		effects[className] = found
	end
	return found
end

local function write(key: string, value: any)
	local className, prop = string.match(key, "^(%w+)%.(%w+)$")
	lastWritten[key] = value
	if className and prop then
		local e = effectOf(className)
		if e then
			(e :: any)[prop] = value
		end
	else
		(Lighting :: any)[key] = value
	end
end

-- equal within what a property stores (numbers are kept as 32-bit floats, colours as 8-bit channels)
local function same(a: any, b: any): boolean
	if type(a) == "number" and type(b) == "number" then
		return math.abs(a - b) < 1e-3
	end
	if typeof(a) == "Color3" and typeof(b) == "Color3" then
		local x, y = a :: Color3, b :: Color3
		return math.abs(x.R - y.R) < 0.004 and math.abs(x.G - y.G) < 0.004 and math.abs(x.B - y.B) < 0.004
	end
	return a == b
end

local function lerp(a: any, b: any, t: number): any
	if type(a) == "number" and type(b) == "number" then
		return a + (b - a) * t
	end
	if typeof(a) == "Color3" and typeof(b) == "Color3" then
		return (a :: Color3):Lerp(b :: Color3, t)
	end
	return if t >= 0.5 then b else a
end

-- remember the server's value whenever something else than this controller changes a property
local function watch(key: string, inst: Instance, prop: string)
	server[key] = (inst :: any)[prop]
	inst:GetPropertyChangedSignal(prop):Connect(function()
		local v = (inst :: any)[prop]
		local mine = lastWritten[key]
		if mine ~= nil and same(v, mine) then
			return -- this controller's own write
		end
		server[key] = v
		dirty = true
	end)
end

local function watchEffect(e: Instance)
	local keys = EFFECT_KEYS[e.ClassName]
	if not keys or effects[e.ClassName] == e then
		return
	end
	effects[e.ClassName] = e
	for _, prop in ipairs(keys) do
		watch(e.ClassName .. "." .. prop, e, prop)
	end
end

-- the preset of an area id (Areas.Worlds.<id>), flattened to "Key" / "Class.Key" values
local function presetFor(id: string): Values
	local w = A.Worlds[id]
	local out: Values = {}
	local base = w and A.Presets[w.Preset]
	local function add(src: any)
		if not src then
			return
		end
		for k, v in pairs(src) do
			if type(v) == "table" and EFFECT_KEYS[k] then
				for p, pv in pairs(v) do
					out[k .. "." .. p] = pv
				end
			elseif table.find(LIGHT_KEYS, k) then
				out[k] = v
			end
		end
	end
	add(base)
	add(w and w.Tint)
	return out
end

local function areaAt(p: Vector3): string?
	for id, w in pairs(A.Worlds) do
		if p.X >= w.MinX and p.X <= w.MaxX and p.Y > (w.MinY or -1e9) then
			return id
		end
	end
	return nil
end

local function position(): Vector3?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	local camera = Workspace.CurrentCamera
	return camera and camera.CFrame.Position or nil
end

local function apply()
	for key, value in pairs(target) do
		local outdoor = server[key]
		if outdoor ~= nil then
			write(key, lerp(outdoor, value, blend))
		end
	end
end

-- LobbyOnly parts: shown while you are in the main lobby, hidden elsewhere (local only)
local inLobby: boolean? = nil
local function showLobbyOnly(part: Instance)
	if part:IsA("BasePart") then
		part.LocalTransparencyModifier = if inLobby then 0 else 1
	end
	for _, d in ipairs(part:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if inLobby then 0 else 1
		end
	end
end

local function updateLobbyOnly(p: Vector3?)
	local LO = A.LobbyOnly
	if not (LO and p) then
		return
	end
	local now = p.X < LO.MaxX
	if now == inLobby then
		return
	end
	inLobby = now
	for _, inst in ipairs(CollectionService:GetTagged(LO.Tag)) do
		showLobbyOnly(inst)
	end
end

function AreaLookController.Current(): string?
	return areaId
end

function AreaLookController:Init() end

function AreaLookController:Start()
	if not (A and A.Enabled) then
		return
	end
	for _, key in ipairs(LIGHT_KEYS) do
		watch(key, Lighting, key)
	end
	for _, child in ipairs(Lighting:GetChildren()) do
		watchEffect(child)
	end
	Lighting.ChildAdded:Connect(watchEffect)
	if A.LobbyOnly then
		CollectionService:GetInstanceAddedSignal(A.LobbyOnly.Tag):Connect(function(inst: Instance)
			if inLobby ~= nil then
				showLobbyOnly(inst)
			end
		end)
	end
	-- which area are you in (4x a second)
	task.spawn(function()
		while true do
			local p = position()
			updateLobbyOnly(p)
			local id = if p then areaAt(p) else nil
			if id ~= areaId then
				if id then
					target = presetFor(id)
					want = 1
					dirty = true -- from one area straight into another: apply the new preset even when the blend is already full
				else
					want = 0
				end
				areaId = id
			end
			task.wait(0.25)
		end
	end)
	-- blend every frame while it moves; one last write of the server's values when it is back outside
	RunService.RenderStepped:Connect(function(dt: number)
		if blend == want then
			if blend == 1 and dirty then
				dirty = false
				apply() -- keeps the preset on top of a server change (an event starting while you are in a cave)
			end
			return
		end
		local step = dt / math.max(0.05, A.BlendSeconds)
		blend = if want > blend then math.min(want, blend + step) else math.max(want, blend - step)
		apply()
	end)
end

return AreaLookController
