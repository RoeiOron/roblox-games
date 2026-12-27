--!strict
-- What is hidden when: during a flight, in clip mode, or when something covers it. Also the screen
-- size.

local FrameManager = require(script.Parent.Parent.ui.FrameManager)

local HudState = require(script.Parent.HudState)

local HudVisibility = {}

-- Scale, clip mode, keep-clear (nothing may cover the LAUNCH button)
function HudVisibility.ScaleFor(viewport: Vector2): number
	local byHeight = math.clamp(viewport.Y / HudState.HUD.HeightRef, HudState.HUD.MinScale, HudState.HUD.MaxScale)
	return math.min(byHeight, viewport.Y / HudState.HUD.FitHeight, viewport.X / HudState.HUD.FitWidth)
end

-- Where a block sits in MainHUD space, from its designed Position / Size / AnchorPoint and the current scale.
-- (Computed, not measured, so it is right even while the block is hidden.)
local function blockRect(block: GuiObject, contentHeight: number?): Rect
	local view = HudState.gui.AbsoluteSize
	local s = HudState.uiScale.Scale
	local position, size, anchor = block.Position, block.Size, block.AnchorPoint
	local extra = block:FindFirstChild("MobileScale") -- the right column is drawn smaller on touch devices
	local k = if extra and extra:IsA("UIScale") then extra.Scale else 1
	local width = (size.X.Scale * view.X + size.X.Offset * s) * k
	local fullHeight = (size.Y.Scale * view.Y + size.Y.Offset * s) * k
	local x = position.X.Scale * view.X + position.X.Offset * s - anchor.X * width
	local y = position.Y.Scale * view.Y + position.Y.Offset * s - anchor.Y * fullHeight
	return Rect.new(x, y, x + width, y + (contentHeight or fullHeight))
end

-- The right column is a top-aligned list: only its visible buttons count.
local function rightContentHeight(right: GuiObject): number
	local total, count = 0, 0
	for _, item in ipairs(right:GetChildren()) do
		if item:IsA("GuiObject") and item.Visible then
			total += item.Size.Y.Offset * HudState.uiScale.Scale
			count += 1
		end
	end
	local layout = right:FindFirstChildOfClass("UIListLayout")
	local gap = if layout then layout.Padding.Offset * HudState.uiScale.Scale else 0
	local extra = right:FindFirstChild("MobileScale")
	local k = if extra and extra:IsA("UIScale") then extra.Scale else 1
	return (total + gap * math.max(0, count - 1)) * k
end

function HudVisibility.applyVisibility()
	for name, block in pairs(HudState.blocks) do
		local base = true
		if name == "StageCard" then
			base = HudState.cardActive
		elseif name == "Banner" then
			base = false -- no "World N · NAME" caption any more
		elseif name == "NextGoal" then
			base = false -- no "Rebirth N more times..." / "Next..." caption any more
		end
		local hidden = ((HudState.clipOn or HudState.flightLock) and HudState.clipSet[name] == true)
			or HudState.clearHidden[name] == true
		block.Visible = base and not hidden
	end
	-- OFFLINE" line (RewardsController puts it straight under the HUD root) is not shown while flying /
	-- clipping
	local offline = if HudState.root then HudState.root:FindFirstChild("OfflineLine") else nil
	if offline and offline:IsA("GuiObject") then
		offline.Visible = not (HudState.clipOn or HudState.flightLock)
	end
end

local function intersects(a: Rect, b: Rect): boolean
	return a.Min.X < b.Max.X and a.Max.X > b.Min.X and a.Min.Y < b.Max.Y and a.Max.Y > b.Min.Y
end

function HudVisibility.recomputeClear()
	for _, name in ipairs(HudState.SIDE_BLOCKS) do
		local block = HudState.blocks[name]
		local hide = false
		if block then
			-- Right: measure with its buttons that are showing, even if the whole column is hidden right now
			local rect = if name == "Right" then blockRect(block, rightContentHeight(block)) else blockRect(block)
			for _, area in pairs(HudState.keepClear) do
				if intersects(rect, area) then
					hide = true
					break
				end
			end
		end
		HudState.clearHidden[name] = hide
	end
	HudVisibility.applyVisibility()
end

function HudVisibility.SetKeepClear(key: string, rect: Rect?)
	if rect then
		local pad = HudState.HUD.KeepClearPadding
		HudState.keepClear[key] = Rect.new(rect.Min.X - pad, rect.Min.Y - pad, rect.Max.X + pad, rect.Max.Y + pad)
	else
		HudState.keepClear[key] = nil
	end
	HudVisibility.recomputeClear()
end

function HudVisibility.SetClipMode(on: boolean)
	HudState.clipOn = on
	if on then
		FrameManager.CloseAll()
	end
	HudVisibility.applyVisibility()
end

function HudVisibility.SetFlightLock(on: boolean)
	if HudState.flightLock == on then
		return
	end
	HudState.flightLock = on
	if on then
		FrameManager.CloseAll()
	end
	HudVisibility.applyVisibility()
end

function HudVisibility.applyScale()
	local size = HudState.gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return -- not laid out yet; the AbsoluteSize signal calls us again
	end
	HudState.uiScale.Scale = HudVisibility.ScaleFor(size)
	HudVisibility.recomputeClear()
end

return HudVisibility
