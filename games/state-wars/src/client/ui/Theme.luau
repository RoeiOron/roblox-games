--!strict
-- Colours, fonts and sizes used on every screen.

local Theme: any = {}

Theme.FONT = Enum.Font.FredokaOne
Theme.NUMFONT = Enum.Font.GothamBold
Theme.WHITE = Color3.new(1, 1, 1)
Theme.BLACK = Color3.new(0, 0, 0)
Theme.DARK = Color3.fromRGB(45, 50, 65)
Theme.GREEN = Color3.fromRGB(70, 200, 90)
Theme.GREY = Color3.fromRGB(150, 155, 165)

-- map palette
Theme.BG = Color3.fromRGB(140, 250, 208) -- tone mapping mutes bright 3D colours, so these are pushed -- flat background
Theme.NEUTRAL_FILL = Color3.fromRGB(108, 108, 108) -- neutral states in this level
Theme.BORDER = Color3.fromRGB(183, 230, 216)
Theme.BATTLE_BG = Color3.fromRGB(150, 250, 212)
Theme.BATTLE_CTX = Color3.fromRGB(226, 247, 239)
Theme.BATTLE_NEUTRAL = Color3.fromRGB(98, 172, 148) -- sage instead of grey
Theme.VIS = 1 -- battle visual scale (bases, units, arrows) when the camera shows the whole country

Theme.NAV_H = 86
Theme.GOLD = Color3.fromRGB(240, 175, 30)
Theme.GEM = Color3.fromRGB(70, 200, 230)
Theme.TOKEN = Color3.fromRGB(165, 95, 230)

return Theme
