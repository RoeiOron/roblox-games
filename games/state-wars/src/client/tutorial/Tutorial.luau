--!strict
-- First-time guide: a pointer finger shows the way, almost no words.
--  * lobby, first join: finger taps PLAY (everything else greyed)
--  * guided first battle (server: easier level 1, bot held): finger drags your base -> grey base again and again
--    until you do it, then the next grey base (4 bases in all), then a swipe across your bases to the enemy,
--    then it keeps pointing at the nearest enemy base until you win
--  * after that win: finger on GAME MODE (a few seconds), SQUAD -> BASE tab -> upgrade the base
--  * later in the lobby: UPGRADES tab -> first upgrade (level 4), SHOP tab -> free pack (level 5)
--  * first battle with a hero: finger taps the hero power, skipped if you already used it
-- Steps are saved on the server (profile.Tut) so each one is shown once. The grey layer gives way after
-- 30 s on a step (the finger stays), so nobody can get stuck behind it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)

local Tut = {}

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(45, 50, 65)
local WHITE = Color3.new(1, 1, 1)
local DIM = Color3.fromRGB(200, 205, 214) -- light grey veil
local DIM_T = 0.62 -- light, see-through veil
local GOLD = Color3.fromRGB(255, 200, 50)
local UNBLOCK_AFTER = 30 -- seconds a blocking step keeps the grey layer
local DRAG_LOOP = 2.0 -- seconds per finger drag

local ctx: any = nil
local root: Frame = nil :: any
local dims: { TextButton } = {}
local ring: Frame = nil :: any
local ringStroke: UIStroke = nil :: any
local hand: TextLabel = nil :: any
local bubble: Frame = nil :: any
local bubbleTxt: TextLabel = nil :: any
local scaleObjs: { UIScale } = {}

local cur: any = nil -- the step on screen: { key, target = fn -> (x, y, w, h)?, text?, dim?, path = fn -> { Vector2 }? }
local shownAt = 0
local sentFlag = false
local abilityUsed = false -- hero power used in this match (button, gamepad or seen cast)
local matchToken = 0
local lobbyKey = ""
local inGuidedMatch = false

local function new(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	o:SetAttribute("NoClick", true) -- the global click sound skips the overlay
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end

local function show(spec: any)
	cur = spec
	shownAt = os.clock()
	bubbleTxt.Text = spec.text or ""
end
local function hide()
	cur = nil
end

local function done(key: string)
	local prof = ctx.getProfile()
	prof.Tut = prof.Tut or {}
	if prof.Tut[key] then
		return
	end
	prof.Tut[key] = true
	ctx.R.Tut:FireServer("done", key)
end

-- targets: functions returning a rectangle in overlay pixels (or nil when not on screen)
local function guiTarget(obj: GuiObject?): () -> (number?, number?, number?, number?)
	return function()
		if not obj or not obj.Parent or obj.AbsoluteSize.X < 1 then
			return nil
		end
		local o = root.AbsolutePosition
		return obj.AbsolutePosition.X - o.X, obj.AbsolutePosition.Y - o.Y, obj.AbsoluteSize.X, obj.AbsoluteSize.Y
	end
end
local function screenOf(p: Vector3): Vector2
	local v = ctx.camera:WorldToScreenPoint(p)
	return Vector2.new(v.X, v.Y) - root.AbsolutePosition
end
-- world points (bases): screen box around them, about a base wide
local function worldTarget(ids: () -> { Vector3 }): () -> (number?, number?, number?, number?)
	return function()
		local pts = ids()
		if #pts == 0 then
			return nil
		end
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		local r = 0
		for _, p in pts do
			local s = screenOf(p)
			r = math.max(r, (screenOf(p + Vector3.new(3, 0, 0)) - s).Magnitude)
			x0, y0, x1, y1 = math.min(x0, s.X), math.min(y0, s.Y), math.max(x1, s.X), math.max(y1, s.Y)
		end
		r = math.max(r, 30)
		return x0 - r, y0 - r, x1 - x0 + 2 * r, y1 - y0 + 2 * r
	end
end

-- point along a polyline, u in 0..1 by length
local function along(pts: { Vector2 }, u: number): Vector2
	if #pts == 1 then
		return pts[1]
	end
	local total = 0
	for i = 2, #pts do
		total += (pts[i] - pts[i - 1]).Magnitude
	end
	local want = total * u
	for i = 2, #pts do
		local seg = (pts[i] - pts[i - 1]).Magnitude
		if want <= seg or i == #pts then
			return pts[i - 1]:Lerp(pts[i], if seg > 0 then math.clamp(want / seg, 0, 1) else 1)
		end
		want -= seg
	end
	return pts[#pts]
end

local function build()
	root = new(
		"Frame",
		{
			Name = "Tutorial",
			Visible = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 200,
			Parent = ctx.gui,
		}
	)
	for i = 1, 4 do
		dims[i] = new(
			"TextButton",
			{
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = DIM,
				BackgroundTransparency = DIM_T,
				BorderSizePixel = 0,
				ZIndex = 1,
				Parent = root,
			}
		)
	end
	ring = new("Frame", { BackgroundTransparency = 1, ZIndex = 2, Parent = root })
	new("UICorner", { CornerRadius = UDim.new(0, 16), Parent = ring })
	ringStroke = new("UIStroke", { Thickness = 4, Color = GOLD, Parent = ring })
	hand = new(
		"TextLabel",
		{
			Text = "\u{1F446}",
			Visible = false,
			BackgroundTransparency = 1,
			TextScaled = true,
			Font = Enum.Font.BuilderSansBold,
			Size = UDim2.fromOffset(64, 64),
			AnchorPoint = Vector2.new(0.35, 0.05),
			ZIndex = 5,
			Parent = root,
		}
	)
	-- the rare short line sits at the top edge, never over the map
	bubble = new(
		"Frame",
		{
			Visible = false,
			Size = UDim2.fromOffset(330, 52),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = WHITE,
			ZIndex = 6,
			Parent = root,
		}
	)
	new("UICorner", { CornerRadius = UDim.new(0, 14), Parent = bubble })
	new("UIStroke", { Thickness = 3, Color = GOLD, Parent = bubble })
	bubbleTxt = new(
		"TextLabel",
		{
			Text = "",
			BackgroundTransparency = 1,
			TextScaled = true,
			TextWrapped = true,
			Font = FONT,
			TextColor3 = DARK,
			Size = UDim2.new(1, -20, 1, -12),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 7,
			Parent = bubble,
		}
	)
	new("UITextSizeConstraint", { MaxTextSize = 24, Parent = bubbleTxt })
	for _, o in { hand, bubble } do
		scaleObjs[#scaleObjs + 1] = new("UIScale", { Parent = o })
	end

	RunService.RenderStepped:Connect(function()
		if not cur then
			root.Visible = false
			return
		end
		root.Visible = true
		local k = math.clamp(ctx.scale(), 0.6, 1.25)
		for _, s in scaleObjs do
			s.Scale = k
		end
		local W, H = root.AbsoluteSize.X, root.AbsoluteSize.Y
		local now = os.clock()
		local blocking = cur.dim == true and now - shownAt < UNBLOCK_AFTER
		local x, y, w, h = nil, nil, nil, nil
		if cur.target then
			x, y, w, h = cur.target()
		end
		for _, d in dims do
			d.Visible = blocking
		end
		bubble.Visible = (cur.text or "") ~= ""
		bubble.Position = UDim2.fromOffset(W / 2, H - 70) -- bottom edge: clear of the level bar and the map
		if x then
			local pad = 8
			local x0, y0 = math.clamp((x :: number) - pad, 0, W), math.clamp((y :: number) - pad, 0, H)
			local x1, y1 =
				math.clamp((x :: number) + (w :: number) + pad, 0, W),
				math.clamp((y :: number) + (h :: number) + pad, 0, H)
			dims[1].Position, dims[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(W, y0)
			dims[2].Position, dims[2].Size = UDim2.fromOffset(0, y1), UDim2.fromOffset(W, H - y1)
			dims[3].Position, dims[3].Size = UDim2.fromOffset(0, y0), UDim2.fromOffset(x0, y1 - y0)
			dims[4].Position, dims[4].Size = UDim2.fromOffset(x1, y0), UDim2.fromOffset(W - x1, y1 - y0)
			ring.Visible = true
			ring.Position, ring.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(x1 - x0, y1 - y0)
			ringStroke.Thickness = 3 + 2 * math.abs(math.sin(now * 4))
		else
			dims[1].Position, dims[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(W, H)
			for i = 2, 4 do
				dims[i].Visible = false
			end
			ring.Visible = false
		end
		-- the finger: drags along the path again and again, or taps the button
		local pts: { Vector2 }? = if cur.path then cur.path() else nil
		if pts and #pts >= 2 then
			hand.Visible = true
			local t = (now - shownAt) % DRAG_LOOP
			local u = math.clamp((t - 0.3) / 1.2, 0, 1)
			u = u * u * (3 - 2 * u)
			local p = along(pts, u)
			hand.Position = UDim2.fromOffset(p.X, p.Y)
			hand.Rotation = 0
			hand.TextTransparency = if t < 0.15 then 1 - t / 0.15 elseif t > 1.7 then math.min(1, (t - 1.7) / 0.2) else 0
		elseif x then
			hand.Visible = true
			local cx, cy = (x :: number) + (w :: number) / 2, (y :: number) + (h :: number) / 2
			local tap = math.abs(math.sin(now * 4.5))
			hand.Position = UDim2.fromOffset(cx, cy + 6 + 14 * tap * k)
			hand.Rotation = -12
			hand.TextTransparency = 0
		else
			hand.Visible = false
		end
	end)
end

local function find(name: string): GuiObject?
	local o = ctx.pageBody:FindFirstChild(name, true)
	return if o and o:IsA("GuiObject") then o else nil
end
-- scroll the tab page so a far-down button is on screen
local function scrollTo(obj: GuiObject)
	local sf: ScrollingFrame = ctx.pageBody
	local top = obj.AbsolutePosition.Y - sf.AbsolutePosition.Y
	local bottom = top + obj.AbsoluteSize.Y
	if top < 0 or bottom > sf.AbsoluteSize.Y then
		local s = math.max(ctx.scale(), 0.01)
		sf.CanvasPosition = Vector2.new(0, math.max(0, sf.CanvasPosition.Y + (top - sf.AbsoluteSize.Y * 0.35) / s))
	end
end

function Tut.refresh()
	if not ctx or inGuidedMatch or ctx.getG() then
		return
	end
	local prof = ctx.getProfile()
	local tut = prof.Tut or {}
	local lvl = prof.Level or 1
	-- finished on their own (or in an earlier session): save it
	if not tut.up then
		for _, v in prof.Upgrades or {} do
			if v > 0 then
				done("up")
				break
			end
		end
	end
	if not tut.shop and (prof.FreePackAt or 0) > 0 then
		done("shop")
	end
	tut = prof.Tut or {}
	if lobbyKey == "mode" and cur and os.clock() - shownAt > 4 then -- shown where to switch modes
		done("mode")
		tut = prof.Tut
	end
	local baseId = prof.Base or Config.DefaultBase
	local baseH = (prof.Heroes or {})[baseId]
	if not tut.squad and baseH and baseH.lvl >= 2 then
		done("squad")
		tut = prof.Tut
	end
	local busy = not ctx.menu.Visible or ctx.packPop.Visible or ctx.result.Visible or ctx.queue.Visible
	local tab = ctx.getActiveTab()
	local spec: any = nil
	if not busy then
		if not tut.match and lvl == 1 then
			if tab == nil then
				spec = { key = "play", target = guiTarget(ctx.playBtn), dim = true }
			end
		elseif not tut.mode and lvl >= 2 then
			if tab == nil and ctx.pvpBtn then
				spec = { key = "mode", target = guiTarget(ctx.pvpBtn) }
			end
		elseif
			not tut.squad
			and lvl >= (Config.Unlocks.Squad or 1)
			and baseH
			and (function()
				local needC, needT = Config.HeroUpgradeCost(baseH.lvl)
				return baseH.cards >= needC and (prof.Tokens or 0) >= needT
			end)()
		then
			if tab ~= "Squad" then
				if ctx.tabBtns and ctx.tabBtns.Squad then
					spec = { key = "sqtab", target = guiTarget(ctx.tabBtns.Squad.btn), dim = true }
				end
			elseif ctx.squad.tab ~= "Base" then
				local b = find("TutTab_Base")
				if b then
					spec = { key = "sqbase", target = guiTarget(b), dim = true }
				end
			else
				local b = find("TutUp_" .. baseId)
				if b then
					if lobbyKey ~= "squp" then
						scrollTo(b)
					end
					spec = { key = "squp", target = guiTarget(b), dim = true }
				end
			end
		elseif not tut.up and lvl >= (Config.Unlocks.Upgrades or 1) and (prof.Coins or 0) >= Config.UpgradeCost(0) then
			if tab == "Upgrades" then
				local b = find("TutBuy_Production") or find("TutBuy_StartUnits")
				if b then
					scrollTo(b)
					spec = { key = "buy", target = guiTarget(b), dim = true }
				end
			elseif ctx.tabBtns and ctx.tabBtns.Upgrades then
				spec = { key = "uptab", target = guiTarget(ctx.tabBtns.Upgrades.btn), dim = true }
			end
		elseif not tut.shop and lvl >= (Config.Unlocks.Shop or 1) and (prof.FreePackAt or 0) <= os.time() then
			if tab == "Shop" then
				local b = find("TutFreePack")
				if b then
					if lobbyKey ~= "pack" then
						scrollTo(b)
					end
					spec = { key = "pack", target = guiTarget(b), dim = true }
				end
			elseif ctx.tabBtns and ctx.tabBtns.Shop then
				spec = { key = "shoptab", target = guiTarget(ctx.tabBtns.Shop.btn), dim = true }
			end
		end
	end
	if spec then
		if lobbyKey ~= spec.key then
			lobbyKey = spec.key
			show(spec)
		else
			cur.target = spec.target -- the button may have been rebuilt
		end
	elseif lobbyKey ~= "" then
		lobbyKey = ""
		hide()
	end
end

local function step(n: number)
	ctx.R.Tut:FireServer("step", n)
end
local function pause(on: boolean)
	ctx.R.Tut:FireServer("pause", on)
end

local function runFirstBattle(token: number)
	local g = ctx.getG()
	local function alive(): boolean
		return token == matchToken and ctx.getG() == g and not ctx.result.Visible
	end
	local function waitUntil(fn: () -> boolean, timeout: number?): boolean
		local t0 = os.clock()
		while alive() and not fn() do
			if timeout and os.clock() - t0 > timeout then
				return false
			end
			task.wait(0.05)
		end
		return alive()
	end
	local function P(i: number): Vector3
		local r = g.regions[i]
		return Vector3.new(r.x, Config.MapY, r.z)
	end
	local function S(i: number): Vector2
		return screenOf(P(i))
	end
	local function ids(list: { number }): () -> { Vector3 }
		return function()
			local out = {}
			for _, i in list do
				out[#out + 1] = P(i)
			end
			return out
		end
	end
	local function mine(): { number }
		local t = {}
		for i, r in g.regions do
			if r.owner == g.you then
				t[#t + 1] = i
			end
		end
		return t
	end
	local function nearest(from: { number }, pred: (any) -> boolean): number?
		local best, bd = nil, math.huge
		for i, r in g.regions do
			if pred(r) then
				for _, f in from do
					local o = g.regions[f]
					local d = (o.x - r.x) ^ 2 + (o.z - r.z) ^ 2
					if d < bd then
						best, bd = i, d
					end
				end
			end
		end
		return best
	end
	local function strongest(list: { number }): number
		local best, bn = list[1], -1
		for _, i in list do
			if (g.regions[i].troops or 0) > bn then
				best, bn = i, g.regions[i].troops or 0
			end
		end
		return best
	end
	local function isGrey(r: any): boolean
		return r.owner == 0
	end
	local function isEnemy(r: any): boolean
		return r.owner > 0 and r.owner ~= g.you
	end

	pause(true)
	if not waitUntil(function()
		return g.regions[1].owner ~= nil and g.regions[1].owner >= 0
	end, 10) then
		pause(false)
		hide()
		return
	end
	local home = mine()[1]
	if not home then
		pause(false)
		return
	end
	-- 1. frozen: the finger drags from your base to the nearest grey base until you do it
	local tgt = nearest({ home }, isGrey)
	if tgt then
		sentFlag = false
		local t2 = tgt :: number
		show({
			target = worldTarget(ids({ home, t2 })),
			dim = true,
			path = function()
				return { S(home), S(t2) }
			end,
		})
		if not waitUntil(function()
			return sentFlag
		end) then
			pause(false)
			hide()
			return
		end
		step(3)
		pause(false)
		hide()
		waitUntil(function()
			return g.regions[t2].owner == g.you or #mine() >= 2
		end, 20)
		if not alive() then
			return
		end
		step(4)
	end
	-- 2. more grey bases (the enemy still waits): 4 bases in all; the finger shows the next one
	while alive() and #mine() < 4 do
		local m = mine()
		local n = nearest(m, isGrey)
		if not n then
			break
		end
		local nn = n :: number
		local src = strongest(m)
		sentFlag = false
		show({
			target = worldTarget(ids({ nn })),
			path = function()
				return { S(src), S(nn) }
			end,
		})
		local had = #m
		waitUntil(function()
			return sentFlag or #mine() ~= had or g.regions[nn].owner ~= 0
		end, 25)
		hide()
		waitUntil(function()
			return #mine() ~= had or g.regions[nn].owner ~= 0
		end, 8)
	end
	if not alive() then
		hide()
		return
	end
	step(5)
	-- 3. the enemy starts; the finger swipes through your bases into the enemy (send them all at once)
	ctx.R.Tut:FireServer("bot")
	pause(false)
	local e = nearest(mine(), isEnemy)
	if e then
		local m = mine()
		local ee = e :: number
		table.sort(m, function(a, b) -- farthest from the enemy first, so the swipe ends on it
			local ra, rb, re = g.regions[a], g.regions[b], g.regions[ee]
			return (ra.x - re.x) ^ 2 + (ra.z - re.z) ^ 2 > (rb.x - re.x) ^ 2 + (rb.z - re.z) ^ 2
		end)
		sentFlag = false
		show({
			target = worldTarget(ids({ ee })),
			text = "Swipe through your bases!",
			path = function()
				local pts = {}
				for _, i in m do
					if g.regions[i].owner == g.you then
						pts[#pts + 1] = S(i)
					end
				end
				pts[#pts + 1] = S(ee)
				return pts
			end,
		})
		waitUntil(function()
			return sentFlag
		end, 10)
		hide()
		waitUntil(function()
			return false
		end, 3)
	end
	-- 4. point at the closest enemy base until you attack it; rest a few seconds after each attack
	while alive() do
		local en = nearest(mine(), isEnemy)
		if not en then
			break
		end
		local ee = en :: number
		local m = mine()
		if #m == 0 then
			break
		end
		local src = strongest(m)
		sentFlag = false
		show({
			target = worldTarget(ids({ ee })),
			path = function()
				return { S(src), S(ee) }
			end,
		})
		waitUntil(function()
			return sentFlag or g.regions[ee].owner == g.you
		end, 3) -- re-aim every 3 s
		if sentFlag then
			hide()
			waitUntil(function()
				return false
			end, 5)
		end
	end
	hide()
end

local function runHeroPower(token: number)
	local g = ctx.getG()
	local function alive(): boolean
		return token == matchToken and ctx.getG() == g and not ctx.result.Visible
	end
	local t0 = os.clock()
	while alive() and not abilityUsed and not (os.clock() - t0 > 6 and (g.cd or 1) <= 0 and ctx.abilityBtn.Visible) do
		task.wait(0.1)
	end
	if abilityUsed then
		done("ab")
		return
	end -- found it on their own
	if not alive() then
		return
	end
	pause(true)
	show({ target = guiTarget(ctx.abilityBtn), dim = true })
	local t1 = os.clock()
	while alive() and not abilityUsed and os.clock() - t1 < 30 do
		task.wait(0.05)
	end
	pause(false)
	hide()
	if abilityUsed then
		done("ab")
	end
end

function Tut.matchStart(data: any)
	if not ctx then
		return
	end
	matchToken += 1
	lobbyKey = ""
	hide()
	inGuidedMatch = false
	abilityUsed = false
	sentFlag = false
	local run = if data.tut then runFirstBattle elseif data.tutAb then runHeroPower else nil
	if not run then
		return
	end
	if data.tut then
		inGuidedMatch = true
		ctx.hint.Visible = false
	end
	local tok = matchToken
	task.spawn(function()
		local ok, err = pcall(run, tok)
		if not ok then
			warn("[Tutorial]", err)
		end
		if tok == matchToken then
			pause(false) -- never leave the battle frozen
			inGuidedMatch = false
			hide()
		end
	end)
end
function Tut.sent()
	sentFlag = true
end
function Tut.ability()
	abilityUsed = true
	local prof = ctx and ctx.getProfile()
	if prof and not (prof.Tut or {}).ab and ctx.getG() then
		done("ab")
	end
end

function Tut.init(c: any)
	ctx = c
	build()
	-- the lobby guides follow whatever is on screen (tabs, popups, profile changes)
	task.spawn(function()
		while true do
			task.wait(0.3)
			local ok, err = pcall(Tut.refresh)
			if not ok then
				warn("[Tutorial]", err)
			end
		end
	end)
end

return Tut
