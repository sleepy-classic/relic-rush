--!nocheck
-- ContractBoard: the outpost's shared contract board. Every player in a server
-- sees the same four offers for the same UTC day, so two players can accept
-- the same contract and both track it independently. Pure: the service passes
-- the template ids in, tests pass the catalogue straight in.
local ContractBoard = {}

local SECONDS_PER_DAY = 86400
local MODULUS = 2147483647

function ContractBoard.day(stamp)
	return math.floor((tonumber(stamp) or os.time()) / SECONDS_PER_DAY)
end

-- Deterministic shuffle seeded by the day number. Same day, same board.
function ContractBoard.forDay(day, templateIds, count)
	local pool = {}
	for index, id in ipairs(templateIds or {}) do
		pool[index] = id
	end
	local seed = (math.floor(tonumber(day) or 0) * 1103515245 + 12345) % MODULUS
	if seed <= 0 then
		seed = seed + MODULUS - 1
	end
	local function nextInt(limit)
		seed = (16807 * seed) % MODULUS
		return (seed % limit) + 1
	end
	for index = #pool, 2, -1 do
		local other = nextInt(index)
		pool[index], pool[other] = pool[other], pool[index]
	end
	local wanted = math.min(math.max(0, math.floor(tonumber(count) or 0)), #pool)
	local out = {}
	for index = 1, wanted do
		out[index] = pool[index]
	end
	return out
end

return ContractBoard
