--!strict
-- Draws every pet, each frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local camera = workspace.CurrentCamera
local localPlayer = Players.LocalPlayer

local PetWorld = require(script.Parent.PetWorld)
require(script.Parent.PetBody)
local PetList = require(script.Parent.PetList)
require(script.Parent.PetJobs)
local PetMovement = require(script.Parent.PetMovement)

-- Frame loop
local parts, cframes = {}, {}
RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local t = os.clock()
	local camPos = camera.CFrame.Position
	table.clear(parts)
	table.clear(cframes)
	for owner, g in PetList.byOwner do
		local char = owner.Character
		local oroot = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- helpers stay on your plot and work (passive income), wherever you are.
		-- "off" = no tree yet / no plot: nothing to pick, so they're hidden.
		local plot = g.plot
		local center = plot and plot:GetAttribute("Center")
		local hasTree = center ~= nil and (plot:GetAttribute("TreeHeight") or 0) > 0
		local want = g.mode
		if not hasTree then
			want = (Config.HelpersFollowOwner and oroot) and "follow" or "off"
		elseif not Config.HelpersFollowOwner then
			want = "work"
		else -- optional old behaviour: work on your plot, follow you everywhere else
			local d = oroot and (PetWorld.flat(oroot.Position) - PetWorld.flat(center)).Magnitude or 0
			if g.mode ~= "work" and d < PetWorld.WORK_ENTER then
				want = "work"
			elseif g.mode == "work" and d > PetWorld.WORK_LEAVE then
				want = "follow"
			elseif g.mode == "off" then
				want = "follow"
			end
		end
		if want ~= g.mode then
			PetList.setMode(g, want)
		end
		local visible = g.mode == "work" or (g.mode == "follow" and oroot ~= nil)
		for i, pet in g.pets do
			if pet.model.Parent ~= (visible and PetWorld.folder or nil) then
				pet.model.Parent = visible and PetWorld.folder or nil
			end
			if visible then
				if not pet.pos then -- first frame: appear at the crate (working) or next to the owner
					local crate = plot and plot:FindFirstChild("HelperCrate")
					local near = function(p: Vector3)
						return p + Vector3.new(PetWorld.rng:NextNumber(-4, 4), 0, PetWorld.rng:NextNumber(-4, 4))
					end
					local start = (g.mode == "work" and crate and near(crate.Position))
						or (oroot and near(oroot.Position))
						or (crate and crate.Position)
						or Vector3.new(0, Config.PadTop, 0)
					pet.pos = start
				end
				if owner == localPlayer or (pet.pos - camPos).Magnitude < PetWorld.DRAW_DIST then
					local rootCF, flap = PetMovement.updatePet(pet, owner, g, oroot, i, #g.pets, dt, t)
					table.insert(parts, pet.root)
					table.insert(cframes, rootCF)
					for _, r in pet.rest do
						table.insert(parts, r.part)
						if r.side ~= 0 and r.hinge then
							table.insert(
								cframes,
								rootCF
									* CFrame.new(r.hinge)
									* CFrame.Angles(0, 0, r.side * flap)
									* CFrame.new(-r.hinge)
									* r.offset
							)
						else
							table.insert(cframes, rootCF * r.offset)
						end
					end
					table.insert(parts, pet.ball)
					table.insert(
						cframes,
						CFrame.new(rootCF.Position + Vector3.new(0, pet.height + 0.6 + math.sin(t * 4) * 0.1, 0))
					)
				end
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

return nil
