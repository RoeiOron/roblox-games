--!strict
-- Fonts and sizes for the screen and for labels in the world.

local InterfaceSettings = {}

-- The HUD is designed for this screen size and shrinks to fit smaller ones.
InterfaceSettings.HUD_DESIGN_HEIGHT = 760
InterfaceSettings.HUD_DESIGN_WIDTH = 1500
InterfaceSettings.HUD_MIN_SCALE = 0.4

InterfaceSettings.FONT_UI = Enum.Font.BuilderSansExtraBold
InterfaceSettings.FONT_WORLD = Enum.Font.BuilderSansBold

-- World labels are sized in studs, so they shrink with distance instead of filling the screen.
InterfaceSettings.SIGN_PX_PER_STUD = 50
InterfaceSettings.SIGN_MAX_DISTANCE = 55

return InterfaceSettings
