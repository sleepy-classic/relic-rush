--!nocheck
-- PlotOwnership: pure bookkeeping for the personal plots around the shared
-- outpost. A session claims exactly one free plot; the claim is released when
-- the player leaves. Only the owner may edit their plot or its displays.
local PlotOwnership = {}

function PlotOwnership.new(count)
	return {
		count = math.max(0, math.floor(tonumber(count) or 0)),
		claims = {}, -- [plotIndex] = userId
		byUser = {}, -- [userId] = plotIndex
	}
end

function PlotOwnership.indexOf(state, userId)
	if type(state) ~= "table" or type(userId) ~= "number" then
		return nil
	end
	return state.byUser[userId]
end

function PlotOwnership.claim(state, userId)
	if type(userId) ~= "number" then
		return nil
	end
	local existing = state.byUser[userId]
	if existing then
		return existing
	end
	for index = 1, state.count do
		if not state.claims[index] then
			state.claims[index] = userId
			state.byUser[userId] = index
			return index
		end
	end
	return nil
end

function PlotOwnership.release(state, userId)
	local index = state.byUser[userId]
	if not index then
		return false
	end
	state.byUser[userId] = nil
	if state.claims[index] == userId then
		state.claims[index] = nil
	end
	return true
end

function PlotOwnership.owner(state, index)
	if type(index) ~= "number" then
		return nil
	end
	return state.claims[index]
end

-- A player may only touch the plot the server assigned to them.
function PlotOwnership.canEdit(state, userId, index)
	return index ~= nil and state.byUser[userId] == index
end

function PlotOwnership.used(state)
	local count = 0
	for _ in pairs(state.byUser) do
		count = count + 1
	end
	return count
end

return PlotOwnership
