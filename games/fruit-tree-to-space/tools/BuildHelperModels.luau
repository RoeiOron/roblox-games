--!strict
--[[
	TEMPLATE CONVENTION (the client code relies on it):
	  Model <HelperKey>
	    Root   invisible part at the FEET, centered, PrimaryPart. FRONT of the pet = -Z.
	    Body   the mesh
	    WingL / WingR  (flyers only) separate meshes, attribute "Hinge" = where they flap from
	  Height grows with rarity, so a Legendary is visibly bigger than a Common.

	Run: loadstring(game.ServerStorage.Tools.BuildHelperModels.Source)().Run()
]]

local Tool = {}

-- generated model -> helper key, yaw fix in degrees (generated pets don't all face the same way)
Tool.MAP = {
	V_ladybug = { "Ladybug", 90 },
	V_snail = { "Snail", 90 },
	V_whitebunny = { "Bunny", 90 },
	V_greenfrog = { "Frog", 90 },
	V_goldenbee = { "GoldenBee", 90 },
	V_brownmonkey = { "Monkey", 90 },
	V_babyskydragon = { "SkyDragon", 150 },
	V_owl = { "Owl", 90 },
	V_fluffycloudsheep = { "CloudSheep", 135 },
	V_squirrel = { "Squirrel", 90 },
	V_panda = { "Panda", 90 },
	V_toucanbird = { "Toucan", 90 },
	V_goldenmonkey = { "GoldenMonkey", 90 },
	V_bluebird = { "Bluebird", 90 },
	V_babypegasus = { "Pegasus", 120 },
	-- super-monkey Legendaries
	V_ninjamonkey = { "NinjaMonkey", 90 },
	V_spacemonkey = { "SpaceMonkey", 115 },
	-- Mystery Fruit exclusives
	V_fruitbat = { "FruitBat", 90 },
	V_starmonkey = { "StarMonkey", 90 },
	V_skyfox = { "SkyFox", 90 },
	-- Secret monkeys
	V_rainbowmonkey = { "RainbowMonkey", 90 },
	V_kingmonkey = { "KingMonkey", 90 },
	V_galaxymonkey = { "GalaxyMonkey", 112 },
	-- Eggs: new Sky + Space pets
	V_butterfly = { "Butterfly", 90 },
	V_dove = { "Dove", 90 },
	V_eagle = { "Eagle", 90 },
	V_alienblob = { "AlienBlob", 90 },
	V_minirobot = { "MiniRobot", 90 },
	V_moonbunny = { "MoonBunny", 90 },
	V_astropup = { "AstroPup", 90 },
	V_ufocat = { "UFOCat", 90 },
	V_cometfox = { "CometFox", 90 },
	V_starjelly = { "StarJelly", 90 },
	V_rocketturtle = { "RocketTurtle", 90 },
	-- Robux pets: these were straightened (model frame = world frame) before going into PetStudio
	V_infernodragon = { "InfernoDragon", 0 },
	V_phoenix = { "Phoenix", 0 },
	V_starunicorn = { "StarUnicorn", 0 },
}
-- (golden pets have no template of their own: ReplicatedStorage.SkyTree.PetModels covers the
-- normal pet in gold at runtime)
Tool.HEIGHT = { Common = 3.4, Uncommon = 3.8, Rare = 4.2, Epic = 4.7, Legendary = 5.3, Secret = 5.9, Exclusive = 6.4 }

function Tool.Run(only: string?)
	local ReplicatedStorage = game:GetService("ReplicatedStorage").SkyTree
	local Config = loadstring(ReplicatedStorage.Config.Source)()
	local folder = ReplicatedStorage:FindFirstChild("HelperModels") or Instance.new("Folder")
	folder.Name = "HelperModels"
	folder.Parent = ReplicatedStorage
	local made = {}
	local studio = workspace:FindFirstChild("PetStudio") or game:GetService("ServerStorage").DevStash.PetStudio
	for _, src in studio:GetChildren() do
		local info = src:IsA("Model") and Tool.MAP[src.Name]
		if info and (not only or only == info[1]) then
			local key, yaw = info[1], info[2]
			local h = Config.Helpers[key]
			local m = src:Clone()
			local base = src:GetAttribute("BaseCF") or src:GetPivot()
			m:PivotTo(CFrame.Angles(0, math.rad(yaw), 0) * base.Rotation)
			local out = Instance.new("Model")
			out.Name = key
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					local n = p.Name:lower()
					p.Name = n:find("left") and "WingL" or n:find("right") and "WingR" or "Body"
					p.Anchored = true
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
					p.CastShadow = p.Name == "Body"
					p.Parent = out
				end
			end
			m:Destroy()
			local cf, size = out:GetBoundingBox()
			out:ScaleTo(Tool.HEIGHT[h.Rarity] / size.Y)
			cf, size = out:GetBoundingBox()
			local root = Instance.new("Part")
			root.Name = "Root"
			root.Size = Vector3.new(0.4, 0.4, 0.4)
			root.Transparency = 1
			root.Anchored = true
			root.CanCollide = false
			root.CanQuery = false
			root.CanTouch = false
			root.CFrame = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
			root.Parent = out
			out.PrimaryPart = root
			out:PivotTo(CFrame.new())
			for _, w in out:GetChildren() do
				if w.Name == "WingL" or w.Name == "WingR" then
					local side = w.Position.X < 0 and -1 or 1
					w.Name = side < 0 and "WingL" or "WingR"
					w:SetAttribute("Hinge", Vector3.new(w.Position.X - side * w.Size.X / 2, w.Position.Y, w.Position.Z))
				end
			end
			out:SetAttribute("Height", size.Y)
			local old = folder:FindFirstChild(key)
			if old then
				old:Destroy()
			end
			out.Parent = folder
			table.insert(made, string.format("%s h=%.1f parts=%d", key, size.Y, #out:GetChildren()))
		end
	end
	return table.concat(made, "\n")
end

return Tool
