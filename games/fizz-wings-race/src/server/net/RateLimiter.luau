--!strict
-- Reusable per-player rate limiter (token bucket on the server clock).
--   if limiter:Allow(player) then ... end                  -- optional cost (default 1)
--   limiter:Reset(player)
-- Every limiter forgets a player on PlayerRemoving.

local Players = game:GetService("Players")

local RateLimiter = {}
RateLimiter.__index = RateLimiter

local registry: { any } = {}

Players.PlayerRemoving:Connect(function(player)
	for _, limiter in ipairs(registry) do
		limiter._buckets[player] = nil
	end
end)

function RateLimiter.new(perSecond: number, burst: number?): any
	assert(type(perSecond) == "number" and perSecond > 0, "RateLimiter.new: perSecond must be > 0")
	local self = setmetatable({
		_rate = perSecond,
		_burst = math.max(1, burst or perSecond),
		_buckets = {},
	}, RateLimiter)
	table.insert(registry, self)
	return self
end

function RateLimiter.Allow(self: any, player: Player, cost: number?): boolean
	local now = os.clock()
	local price = cost or 1
	local bucket = self._buckets[player]
	if not bucket then
		bucket = { tokens = self._burst, time = now }
		self._buckets[player] = bucket
	end
	-- tokens refill at _rate per second, capped at _burst
	bucket.tokens = math.min(self._burst, bucket.tokens + (now - bucket.time) * self._rate)
	bucket.time = now
	if bucket.tokens >= price then
		bucket.tokens -= price
		return true
	end
	return false
end

function RateLimiter.Reset(self: any, player: Player)
	self._buckets[player] = nil
end

return RateLimiter
