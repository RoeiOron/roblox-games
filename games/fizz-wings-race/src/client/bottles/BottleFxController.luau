--!strict
-- The bottle SIZE LEVELS as seen on EVERY player's bottle. The server grows the bottle
-- (BottleService.ApplySize: model scale, hand / beside-you weld, player attributes BottleLevel /
-- BottleLevels); this adds the fx
--   * a level-up: a burst of fizz in the bottle's colour (twice as much at MAX). The local player also hears the inflate (pitch
--     rises with the level, cut short), sees "⬆ SIZE 4/8" by the head, and at MAX gets a cork pop + "MAX SIZE! Rebirth ..."
--   * from LeakFrom of the bar on, fizz leaks out of the cap (more the fuller); from TrembleFrom on the bottle trembles around
--     its rest (the weld attribute BaseC0) — never while hugged in flight, never in the middle of a shake jump; at MAX it glows
--   * a rebirth (back to level 0 from at least DeflateFrom of the bar): a big burst + the deflate sound (local player)
-- All of it is local and cosmetic: the emitters / light are client-made children of the replicated bottle model.
-- "Reduce effects" halves the particles and the tremble; ReducedMotionEnabled turns the tremble off.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)
local ShakeController = require(script.Parent.Parent.shaking.ShakeController)
local SoundController = require(script.Parent.Parent.audio.SoundController)

local BottleFxController = { Priority = 55 }

local SIZE = Config.BottleSize
local HOLD = Config.BottleHold
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local HANDLE_SIZE = 0.5 -- the Handle part of every bottle model at scale 1 (ModelForge): its size tells the bottle's scale here

local localPlayer = Players.LocalPlayer

type Watch = {
	player: Player,
	level: number, -- last BottleLevel seen (-1 = none yet)
	levels: number,
	model: Model?,
	handle: BasePart?,
	weld: Weld?,
	leak: ParticleEmitter?,
	burst: ParticleEmitter?,
	light: PointLight?,
	trembling: boolean,
}

local watches: { [Player]: Watch } = {}
local connections: { [Player]: { RBXScriptConnection } } = {}
local lowFx = false
local reducedMotion = false -- GuiService.ReducedMotionEnabled (read safely: older clients may not have it)

-- Helpers
local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key] or ""
	end))
end

local function fraction(w: Watch): number
	return if w.levels > 0 then math.clamp(w.level / w.levels, 0, 1) else 0
end

local function hugged(w: Watch): boolean
	return w.weld ~= nil and w.weld:GetAttribute("Hugged") == true
end

-- a sound that should not drag on (the level-up inflate): fade it out after SoundSeconds
local function cutShort(sound: Sound?)
	if not sound then
		return
	end
	task.delay(SIZE.SoundSeconds, function()
		if sound.Parent then
			local fade = TweenService:Create(sound, TweenInfo.new(0.15), { Volume = 0 })
			fade.Completed:Once(function()
				sound:Destroy()
			end)
			fade:Play()
		end
	end)
end

-- Emitters on a bottle (rebuilt when the model changes: equip, respawn)
local function bindModel(w: Watch)
	local character = w.player.Character
	local found = character and character:FindFirstChild(HOLD.ModelName)
	local model: Model? = if found and found:IsA("Model") then found else nil
	if model == w.model then
		if model and not (w.weld and w.weld.Parent) and w.handle then
			local weld = w.handle:FindFirstChild(HOLD.WeldName) -- the weld can replicate after the model
			w.weld = if weld and weld:IsA("Weld") then weld else nil
		end
		return
	end
	w.model, w.handle, w.weld, w.leak, w.burst, w.light, w.trembling = model, nil, nil, nil, nil, nil, false
	if not model then
		return
	end
	local found2 = model.PrimaryPart or model:FindFirstChild("Handle")
	if not (found2 and found2:IsA("BasePart")) then
		return
	end
	local handle: BasePart = found2
	w.handle = handle
	local weld = handle:FindFirstChild(HOLD.WeldName)
	w.weld = if weld and weld:IsA("Weld") then weld else nil
	local id = model:GetAttribute("BottleId")
	local spec = (if type(id) == "string" then SIZE.Bottles[id] else nil) or SIZE.Default
	local color: Color3 = spec.Color
	local nozzle = handle:FindFirstChild("Nozzle")
	local cap: Instance = if nozzle and nozzle:IsA("Attachment") then nozzle else handle

	local leak = Instance.new("ParticleEmitter")
	leak.Name = "SizeLeak"
	leak.Texture = SPARKLE
	leak.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	leak.Size = NumberSequence.new(0.5, 0)
	leak.Transparency = NumberSequence.new(0.1, 1)
	leak.Lifetime = NumberRange.new(0.4, 0.8)
	leak.Speed = NumberRange.new(4, 9)
	leak.SpreadAngle = Vector2.new(30, 30)
	leak.EmissionDirection = Enum.NormalId.Top
	leak.LightEmission = 0.6
	leak.Rate = 0
	leak.Parent = cap
	w.leak = leak

	local burst = Instance.new("ParticleEmitter")
	burst.Name = "SizeBurst"
	burst.Texture = SPARKLE
	burst.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	burst.Transparency = NumberSequence.new(0, 1)
	burst.Lifetime = NumberRange.new(0.35, 0.7)
	burst.Speed = NumberRange.new(10, 20)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.LightEmission = 0.7
	burst.Rate = 0
	burst.Parent = handle
	w.burst = burst

	local light = Instance.new("PointLight")
	light.Name = "SizeGlow"
	light.Color = color
	light.Brightness = SIZE.MaxLight.Brightness
	light.Range = SIZE.MaxLight.Range
	light.Enabled = false
	light.Parent = handle
	w.light = light
end

-- a burst of fizz out of the bottle (fast enough to leave even a giant bottle)
local function emit(w: Watch, count: number)
	local burst, handle = w.burst, w.handle
	if not (burst and handle and burst.Parent) then
		return
	end
	local scale = math.clamp(handle.Size.X / HANDLE_SIZE, 1, 8)
	burst.Speed = NumberRange.new(10 * scale, 20 * scale)
	burst.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * math.sqrt(scale)), NumberSequenceKeypoint.new(1, 0) })
	burst:Emit(math.max(1, math.floor(count * (if lowFx then 0.5 else 1))))
end

-- Level changes
local function onLevel(w: Watch, level: number, levels: number)
	local old, oldLevels = w.level, w.levels
	w.level, w.levels = level, levels
	local before = w.model
	bindModel(w)
	if old < 0 or w.model ~= before then
		return -- the first value (join) or a new bottle (equip / respawn): no fx
	end
	local mine = w.player == localPlayer
	if level > old then
		local atMax = levels > 0 and level >= levels
		emit(w, if atMax then SIZE.BurstCount * 2 else SIZE.BurstCount)
		if mine then
			cutShort(SoundController.Play("BottleInflate", { pitch = 0.85 + 0.5 * fraction(w), volume = 0.7 }))
			PopupController.ShowText(fill(SIZE.PopupFormat, { level = tostring(level), levels = tostring(levels) }))
			if atMax then
				SoundController.Play("BottlePop", { volume = 0.9 })
				PopupController.Toast(SIZE.MaxToast, "Good")
			end
		end
	elseif level == 0 and old > 0 and old / math.max(1, oldLevels) >= SIZE.DeflateFrom then
		-- a rebirth let the pressure out
		emit(w, SIZE.BurstCount * 2)
		if mine then
			SoundController.Play("BottleDeflate", { volume = 0.9 })
		end
	end
end

local function watch(player: Player)
	if watches[player] then
		return
	end
	local w: Watch = {
		player = player,
		level = -1,
		levels = 0,
		model = nil,
		handle = nil,
		weld = nil,
		leak = nil,
		burst = nil,
		light = nil,
		trembling = false,
	}
	watches[player] = w
	local function read()
		local level = player:GetAttribute("BottleLevel")
		local levels = player:GetAttribute("BottleLevels")
		if type(level) == "number" and type(levels) == "number" then
			onLevel(w, level, levels)
		end
	end
	connections[player] = {
		player:GetAttributeChangedSignal("BottleLevel"):Connect(read),
		player:GetAttributeChangedSignal("BottleLevels"):Connect(read),
	}
	read()
end

local function unwatch(player: Player)
	for _, c in ipairs(connections[player] or {}) do
		c:Disconnect()
	end
	connections[player] = nil
	watches[player] = nil
end

-- Leak / glow / rest (4x a second) and the tremble (every frame)
local function refresh(w: Watch)
	bindModel(w)
	local f = fraction(w)
	local inFlight = hugged(w)
	if w.leak then
		local k = if SIZE.LeakFrom < 1 then math.clamp((f - SIZE.LeakFrom) / (1 - SIZE.LeakFrom), 0, 1) else 0
		w.leak.Rate = if inFlight then 0 else SIZE.LeakRate * k * (if lowFx then 0.5 else 1)
	end
	if w.light then
		w.light.Enabled = not inFlight and w.levels > 0 and w.level >= w.levels
	end
	local wasTrembling = w.trembling
	w.trembling = w.weld ~= nil and not inFlight and f >= SIZE.TrembleFrom and not reducedMotion
	local weld = w.weld
	if weld and not inFlight and not w.trembling and not (w.player == localPlayer and ShakeController.IsShaking()) then
		-- back to the rest after a tremble (or after a jump that missed a size change)
		local base = weld:GetAttribute("BaseC0")
		if typeof(base) == "CFrame" and (wasTrembling or (weld.C0.Position - base.Position).Magnitude > 0.01) then
			weld.C0 = base
		end
	end
end

local function tremble()
	local t = os.clock()
	for _, w in pairs(watches) do
		local weld = w.weld
		if not (w.trembling and weld and weld.Parent) then
			continue
		end
		if w.player == localPlayer and ShakeController.IsShaking() then
			continue
		end
		local base = weld:GetAttribute("BaseC0")
		if typeof(base) ~= "CFrame" or weld:GetAttribute("Hugged") then
			continue
		end
		local k = math.clamp((fraction(w) - SIZE.TrembleFrom) / math.max(0.001, 1 - SIZE.TrembleFrom), 0, 1)
		local angle = math.rad(SIZE.TrembleAngle + (SIZE.MaxTrembleAngle - SIZE.TrembleAngle) * k)
			* (if lowFx then 0.5 else 1)
		local s = SIZE.TrembleSpeed
		weld.C0 = base * CFrame.Angles(angle * math.sin(t * s), 0, angle * math.cos(t * s * 1.3))
	end
end

-- Lifecycle
function BottleFxController:Init() end

function BottleFxController:Start()
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(unwatch)
	for _, player in ipairs(Players:GetPlayers()) do
		watch(player)
	end
	RunService.RenderStepped:Connect(tremble)
	task.spawn(function()
		while true do
			lowFx = SettingsController.Get("lowFx")
			local ok, value = pcall(function()
				return (GuiService :: any).ReducedMotionEnabled
			end)
			reducedMotion = ok and value == true
			for _, w in pairs(watches) do
				refresh(w)
			end
			task.wait(0.25)
		end
	end)
end

return BottleFxController
