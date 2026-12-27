--!strict
-- Swings and cooldowns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local RagdollService = require(script.Parent.Parent.ragdoll.RagdollService)
local BugService = require(script.Parent.Parent.bugs.BugService)

local WeaponState = require(script.Parent.WeaponState)
local WeaponTools = require(script.Parent.WeaponTools)
local Shooting = require(script.Parent.Shooting)

local Swinging = {}

local function handPos(char: Model, root: BasePart): Vector3
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	return hand and (hand :: BasePart).Position or root.Position + Vector3.new(0, 1.5, 0)
end

local function cool(player: Player, key: string, cd: number): boolean
	local t = WeaponState.lastUse[player] or {}
	WeaponState.lastUse[player] = t
	if os.clock() - (t[key] or 0) < cd * 0.85 then
		return false
	end
	t[key] = os.clock()
	return true
end

function Swinging.use(player: Player, key: any, aim: any)
	local w = typeof(key) == "string" and WeaponState.W[key]
	if type(w) ~= "table" or key == "Bat" or key == "Axe" or not WeaponState.finite(aim) then
		return
	end
	local char = player.Character
	local root = WeaponState.rootOf(char)
	if not (char and root and char:FindFirstChild(key)) or not WeaponTools.Owns(player, key) then
		return
	end
	if RagdollService.IsRagdolled(char) or not cool(player, key, w.Cooldown) then
		return
	end
	local from = handPos(char, root)
	local dir = aim - from
	dir = dir.Magnitude > 0.5 and dir.Unit or root.CFrame.LookVector
	if key == "Blaster" then
		-- a gust: everything in a long box in front of you flies away
		local flat = Vector3.new(dir.X, 0, dir.Z)
		flat = flat.Magnitude > 0.05 and flat.Unit
			or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		WeaponState.fx:FireAllClients("Gust", from, flat, w.Range)
		local function inGust(p: Vector3): number?
			local rel = p - root.Position
			local along = rel:Dot(flat)
			local side = (rel - flat * along)
			if
				along > 0.5
				and along <= w.Range
				and Vector3.new(side.X, 0, side.Z).Magnitude <= w.Width
				and math.abs(side.Y) <= 10
			then
				return along
			end
			return nil
		end
		for _, d in RagdollService.Dummies() do
			local t = d.Parent and (d:FindFirstChild("UpperTorso") or WeaponState.rootOf(d)) :: BasePart?
			local along = t and inGust(t.Position)
			if t and along then
				local k = 1 - 0.5 * along / w.Range
				Shooting.hitModel(player, d, t, flat, w.Push * k, w.Up * k, w.Icon, WeaponState.HP.Blaster)
			end
		end
		for _, other in Players:GetPlayers() do
			local r = other ~= player and WeaponState.rootOf(other.Character)
			local along = r and inGust(r.Position)
			if r and along then
				local k = 1 - 0.5 * along / w.Range
				Shooting.hitModel(player, other.Character :: Model, r, flat, w.Push * k, w.Up * k, w.Icon)
			end
		end
		local now = workspace:GetServerTimeNow()
		for _, bug in BugService.BugsOf(player) do
			local bp = BugPath.Position(bug, now)
			if bp and inGust(bp) then
				BugService.Swat(player, bug, "Fruit")
			end
		end
		return
	end
	from += dir * 1.2
	if key == "Slingshot" then
		Shooting.shoot(player, key, from, aim, function(at, hit, proj)
			proj:Destroy()
			WeaponState.fx:FireAllClients("Ping", at)
			if not hit then
				Shooting.swatNear(player, at, 2)
				return
			end
			local m = Shooting.modelOf(hit.Instance)
			if m then
				Shooting.hitModel(
					player,
					m,
					hit.Instance :: BasePart,
					at - from,
					w.Push,
					w.Up,
					w.Icon,
					WeaponState.HP.Slingshot
				)
			end
		end)
	elseif key == "Rocket" then
		Shooting.shoot(player, key, from, from + dir * w.Range, function(at, _, proj)
			proj:Destroy()
			Shooting.explode(player, at, w, WeaponState.HP.Rocket)
		end)
	elseif key == "Bomb" then
		Shooting.shoot(player, key, from, aim, function(at, _, proj)
			-- it lands, fizzes for a moment, then BOOM
			proj.CFrame = CFrame.new(at + Vector3.new(0, 0.8, 0))
			WeaponState.fx:FireAllClients("Fuse", proj, w.Fuse)
			task.delay(w.Fuse, function()
				if proj.Parent then
					local p = proj.Position
					proj:Destroy()
					Shooting.explode(player, p, w, WeaponState.HP.Bomb)
				end
			end)
		end)
	end
	local t = WeaponState.lastUse[player]
	if t and not t["_used" .. key] then
		t["_used" .. key] = true
		WeaponState.logEvent(player, "Weapon_Use_" .. key)
	end
end

-- the axe: the client saw its swing touch a dummy / player / one of your bugs
function Swinging.melee(player: Player, key: any, target: any, partName: any)
	if key ~= "Axe" or typeof(target) ~= "Instance" then
		return
	end
	local w = WeaponState.W.Axe
	local char = player.Character
	local root = WeaponState.rootOf(char)
	if not (char and root and char:FindFirstChild("Axe")) or not WeaponTools.Owns(player, "Axe") then
		return
	end
	if RagdollService.IsRagdolled(char) or not cool(player, "Axe", w.Cooldown) then
		return
	end
	local bugs = workspace:FindFirstChild("SkyTreeBugs")
	if bugs and target.Parent == bugs then
		local bp = BugPath.Position(target, workspace:GetServerTimeNow())
		if bp and (bp - root.Position).Magnitude <= (Config.Bugs.SwatRange or 15) then
			BugService.Swat(player, target, "Fruit")
		end
		return
	end
	if not target:IsA("Model") then
		return
	end
	local m, victim = Shooting.modelOf(target:FindFirstChildWhichIsA("BasePart") or target)
	if m ~= target then
		return
	end
	local part = typeof(partName) == "string" and target:FindFirstChild(partName) or nil
	if not (part and part:IsA("BasePart")) then
		part = (target:FindFirstChild("UpperTorso") or WeaponState.rootOf(target)) :: BasePart?
	end
	if not part or (part.Position - root.Position).Magnitude > w.Reach + w.Radius + 5 then
		return
	end
	local dir = part.Position - root.Position
	if not victim then
		-- a dummy's arm or leg pops off (cartoon poof), the body flies a little
		local limb = RagdollService.LimbOf(part.Name)
		if limb and limb ~= "Torso" then
			RagdollService.Chop(target, limb, Vector3.new(dir.X, 0, dir.Z).Unit, nil, player)
		end
	end
	Shooting.hitModel(player, target, part :: BasePart, dir, w.Push, w.Up, w.Icon, WeaponState.HP.Axe)
end

return Swinging
