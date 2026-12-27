--!strict
-- Where messages stack up.

local UI = require(script.Parent.Parent.UI)

local HudParts = require(script.Parent.HudParts)

local NoteList: any = {}

-- Bottom-left: messages + key hints
-- messages draw ABOVE the Alien Screen / register / pump screens (their own ScreenGui, same 1080p scaling)
local notesGui = UI.screen("StationNotes", 7)
local notesRoot = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, notesGui)
local notesScale = UI.make("UIScale", {}, notesRoot)
local function rescaleNotes()
	notesScale.Scale = HudParts.scale.Scale
	notesRoot.Size = HudParts.root.Size
end
HudParts.scale:GetPropertyChangedSignal("Scale"):Connect(rescaleNotes)
HudParts.root:GetPropertyChangedSignal("Size"):Connect(rescaleNotes)
rescaleNotes()
NoteList.notes = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -222),
		Size = UDim2.fromOffset(760, 320),
		BackgroundTransparency = 1,
	},
	notesRoot
)
UI.make(
	"UIListLayout",
	{
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	},
	NoteList.notes
)
NoteList.noteOrder = 0

return NoteList
