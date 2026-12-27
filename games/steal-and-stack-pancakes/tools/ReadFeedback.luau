--!strict
-- Prints the newest feedback notes. Paste into the Studio command bar (needs Studio access to API services).

local COUNT = 50
local STORE = "PancakeFeedback_v1" -- same as settings/Feedback

local store = game:GetService("DataStoreService"):GetDataStore(STORE)
local keys = {}
local pages = store:ListKeysAsync("fb_")
while true do
	for _, k in ipairs(pages:GetCurrentPage()) do
		table.insert(keys, k.KeyName)
	end
	if pages.IsFinished then
		break
	end
	pages:AdvanceToNextPageAsync()
end
for i = #keys, math.max(1, #keys - COUNT + 1), -1 do
	local e = store:GetAsync(keys[i])
	if type(e) == "table" then
		print(os.date("!%d/%m %H:%M", e.at), string.rep("⭐", e.r), e.dev, "rebirths " .. e.rb, e.t)
	end
end
