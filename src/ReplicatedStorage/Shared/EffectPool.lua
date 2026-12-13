--!nocheck
-- EffectPool: a fixed pool. The factory runs once per item when the pool is
-- made, so the pool size is the hard cap for the whole session. When every
-- item is busy the pool reuses the next one in line; it never builds another.
local EffectPool = {}
EffectPool.__index = EffectPool

function EffectPool.new(name, cap, factory)
	local rounded = math.max(1, math.floor(tonumber(cap) or 1))
	local self = setmetatable({}, EffectPool)
	self.name = name
	self.cap = rounded
	self.items = {}
	self.created = 0
	self.active = 0
	self.steals = 0
	self.cursor = 1
	for index = 1, rounded do
		local item = factory(index)
		if type(item) == "table" then
			item.index = index
			item.pool = self
			item.active = false
		else
			item = { index = index, pool = self, active = false, value = item }
		end
		self.items[index] = item
		self.created = self.created + 1
	end
	return self
end

-- A free item, or the next one in line when every item is busy.
function EffectPool:acquire()
	local count = #self.items
	if count == 0 then
		return nil
	end
	for offset = 0, count - 1 do
		local index = ((self.cursor - 1 + offset) % count) + 1
		local item = self.items[index]
		if not item.active then
			item.active = true
			self.active = self.active + 1
			self.cursor = (index % count) + 1
			return item
		end
	end
	local item = self.items[self.cursor]
	self.cursor = (self.cursor % count) + 1
	self.steals = self.steals + 1
	return item
end

function EffectPool:release(item)
	if type(item) ~= "table" or not item.active then
		return false
	end
	item.active = false
	self.active = math.max(0, self.active - 1)
	return true
end

function EffectPool:count()
	return #self.items
end

return EffectPool
