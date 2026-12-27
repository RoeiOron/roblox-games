--!strict
-- The one Halloween switch. The event lives in shared/halloween, server/events/halloween and
-- client/events/halloween, and turns itself off after EndsAt.
local C = {}
C.Enabled = false -- event over: switched off for the Operation Earth update
C.EndsAt = 1793491200
function C.on(): boolean
	return C.Enabled and os.time() < C.EndsAt
end
return C
