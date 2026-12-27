--!strict
-- The screens on the pumps.

local Util = require(script.Parent.Parent.util.Util)

local FuelState = require(script.Parent.FuelState)

local PumpScreens = {}

-- Pump screen

function PumpScreens.refreshScreens()
	for i, p in FuelState.pumps do
		local open = i <= FuelState.state:pumpCount()
		if p.shownOpen ~= open then
			-- a locked pump isn't built yet: only its "pump expansion" pad (LockedOnly parts) shows
			p.shownOpen = open
			for _, d in p.model:GetDescendants() do
				if d:IsA("BasePart") and d.Name ~= "CarStop" and d.Name ~= "Holster" then
					local lockedOnly = d:GetAttribute("LockedOnly") == true
					if d:GetAttribute("BaseT") == nil then
						d:SetAttribute("BaseT", if d:GetAttribute("Hidden") then 0 else d.Transparency)
						d:SetAttribute("BaseC", d.CanCollide)
					end
					local show = if lockedOnly then not open else open
					d.Transparency = if d:GetAttribute("Hidden") or not show
						then 1
						else d:GetAttribute("BaseT") :: number
					d.CanCollide = show and d:GetAttribute("BaseC") == true
					d.CanQuery = show
				elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("Light") then
					local g: any = d
					if g:GetAttribute("BaseEn") == nil then
						g:SetAttribute("BaseEn", g.Enabled)
					end
					local par = d.Parent
					local lockedOnly = par ~= nil and par:GetAttribute("LockedOnly") == true
					g.Enabled = g:GetAttribute("BaseEn") == true and (if lockedOnly then not open else open)
				end
			end
		end
		-- FUEL STORAGE screen (on the pump face, above the fuel-type buttons). Clear rows: one row per fuel =
		-- its coloured tag, a bar that empties, and "45 / 100 L" — the row turns red with LOW / EMPTY (then:
		-- order a jerry can).
		local sg = (p.model:FindFirstChild("Screen") :: Instance):FindFirstChild("StorageGui")
		if sg then
			local board = sg:FindFirstChild("TankBoard") :: Frame?
			if not board then
				for _, c in sg:GetChildren() do
					if c:IsA("GuiObject") then
						c.Visible = false
					end
				end
				local fb = Instance.new("Frame")
				fb.Name = "TankBoard"
				fb.Size = UDim2.fromScale(1, 1)
				fb.BackgroundColor3 = Color3.fromRGB(18, 22, 28)
				fb.BorderSizePixel = 0
				fb.Parent = sg
				local head = Instance.new("TextLabel")
				head.BackgroundTransparency = 1
				head.Size = UDim2.fromScale(1, 0.2)
				head.Font = Enum.Font.GothamBlack
				head.TextScaled = true
				head.TextColor3 = Color3.fromRGB(255, 255, 255)
				head.Text = "⛽ FUEL IN TANKS"
				head.Parent = fb
				local COLORS = {
					D = Color3.fromRGB(215, 125, 25),
					["87"] = Color3.fromRGB(30, 160, 60),
					["89"] = Color3.fromRGB(170, 175, 185),
					["93"] = Color3.fromRGB(30, 70, 200),
				}
				for k, ft in FuelState.cfg.FuelTypes do
					local row = Instance.new("Frame")
					row.Name = "Row_" .. ft
					row.BackgroundTransparency = 1
					row.Position = UDim2.fromScale(0.04, 0.22 + (k - 1) * 0.195)
					row.Size = UDim2.fromScale(0.92, 0.17)
					row.Parent = fb
					local tag = Instance.new("TextLabel")
					tag.Size = UDim2.fromScale(0.2, 1)
					tag.BackgroundColor3 = COLORS[ft] or Color3.fromRGB(120, 120, 120)
					tag.BorderSizePixel = 0
					tag.Font = Enum.Font.GothamBlack
					tag.TextScaled = true
					tag.TextColor3 = Color3.fromRGB(255, 255, 255)
					tag.Text = ft
					tag.Parent = row
					local track = Instance.new("Frame")
					track.Name = "Track"
					track.Position = UDim2.fromScale(0.23, 0)
					track.Size = UDim2.fromScale(0.77, 1)
					track.BackgroundColor3 = Color3.fromRGB(50, 55, 64)
					track.BorderSizePixel = 0
					track.Parent = row
					local fill = Instance.new("Frame")
					fill.Name = "Fill"
					fill.Size = UDim2.fromScale(0, 1)
					fill.BackgroundColor3 = COLORS[ft] or Color3.fromRGB(120, 120, 120)
					fill.BorderSizePixel = 0
					fill.Parent = track
					local txt = Instance.new("TextLabel")
					txt.Name = "Amount"
					txt.BackgroundTransparency = 1
					txt.Size = UDim2.fromScale(0.96, 0.9)
					txt.Position = UDim2.fromScale(0.02, 0.05)
					txt.Font = Enum.Font.GothamBold
					txt.TextScaled = true
					txt.TextColor3 = Color3.fromRGB(255, 255, 255)
					txt.TextStrokeTransparency = 0.3
					txt.ZIndex = 3
					txt.Parent = track
				end
				board = fb
			end
			for _, ft in FuelState.cfg.FuelTypes do
				local row = (board :: Frame):FindFirstChild("Row_" .. ft)
				if row then
					local track = row:FindFirstChild("Track") :: Frame
					local l = FuelState.state:tank(p.tank, ft)
					local frac = math.clamp(l / FuelState.cfg.TankCapacity, 0, 1)
					local fill = track:FindFirstChild("Fill") :: Frame
					fill.Size = UDim2.fromScale(frac, 1)
					local txt = track:FindFirstChild("Amount") :: TextLabel
					if l < 1 then
						txt.Text = "EMPTY — bring a jerry can"
						track.BackgroundColor3 = Color3.fromRGB(150, 30, 30)
					elseif frac < 0.2 then
						txt.Text = string.format("LOW  %d / %d L", math.floor(l), FuelState.cfg.TankCapacity)
						track.BackgroundColor3 = Color3.fromRGB(120, 40, 30)
					else
						txt.Text = string.format("%d / %d L", math.floor(l), FuelState.cfg.TankCapacity)
						track.BackgroundColor3 = Color3.fromRGB(50, 55, 64)
					end
				end
			end
		end
		local lines = {}
		if open then
			for _, ft in FuelState.cfg.FuelTypes do
				local l = FuelState.state:tank(p.tank, ft)
				local bars = math.floor(l / FuelState.cfg.TankCapacity * 6 + 0.5)
				table.insert(
					lines,
					string.format(
						"%-2s %s %2dL",
						ft,
						string.rep("█", bars) .. string.rep("·", 6 - bars),
						math.floor(l)
					)
				)
			end
		else
			table.insert(lines, "LOCKED")
		end
		Util.setSurfaceText(p.model:FindFirstChild("Screen") :: Instance, table.concat(lines, "\n"))
		p.holsterPrompt.Enabled = open
		local refill = p.model:FindFirstChild("RefillPrompt", true) :: ProximityPrompt?
		if refill then
			refill.Enabled = open
		end
		if not open then
			p.holster.Transparency = 1
		elseif p.nozzleWith == nil and not p.attached then
			p.holster.Transparency = 1 -- the pump mesh shows the nozzle; the holster is just the prompt anchor
		end
	end
end

return PumpScreens
