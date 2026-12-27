--!strict
-- One font for every text on the screen, also for texts added later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local SkinBasics = require(script.Parent.SkinBasics)

local FontLook = {}

-- One font everywhere: every TextLabel / TextButton / TextBox in PlayerGui and every in-world label
-- (BillboardGui / SurfaceGui), including ones built later. Cream-tinted text turns white.
FontLook.FONT_LOOK = ShopUiConfig.Font
local FACE = Font.new(FontLook.FONT_LOOK.Family, FontLook.FONT_LOOK.Weight)

local function restyle(d: Instance)
	if not (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) then
		return
	end
	local t = d :: TextLabel
	if t:GetAttribute("KeepFont") then
		return
	end
	if t.FontFace.Family ~= FACE.Family or t.FontFace.Weight ~= FACE.Weight then
		t.FontFace = Font.new(FACE.Family, FACE.Weight, t.FontFace.Style)
	end
	local c = t.TextColor3
	if FontLook.FONT_LOOK.WhitenCream and c.R > 0.95 and c.G > 0.92 and c.B > 0.72 and c.B < 0.97 then
		t.TextColor3 = SkinBasics.WHITE
	end
end

function FontLook.watchFonts(root: Instance)
	for _, d in ipairs(root:GetDescendants()) do
		restyle(d)
	end
	root.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			task.defer(restyle, d) -- after the builder has set its own font / colour
		end
	end)
end

return FontLook
