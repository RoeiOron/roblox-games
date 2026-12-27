--!strict
-- What the weapon files share.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local WeaponState: any = {}

WeaponState.W = Config.Weapons
WeaponState.HP = Config.Ragdoll.Health or {}

WeaponState.lastUse = {} -- [Player] = { [key] = os.clock() }

function WeaponState.logEvent(player: Player, name: string)
	local fields = {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "Tree "
			.. tostring(player:GetAttribute("TreeTier") or "?"),
	}
	pcall(AnalyticsService.LogCustomEvent, AnalyticsService, player, name, 1, fields)
end

function WeaponState.finite(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e6
end

function WeaponState.rootOf(m: Model?): BasePart?
	return m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
end

return WeaponState
