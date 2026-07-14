-- shared/util.lua
-- Small shared helpers usable on both client and server.

Util = {}

-- Clamp n into [min, max].
function Util.Clamp(n, min, max)
    if n < min then return min end
    if n > max then return max end
    return n
end

-- Count entries in a keyed table.
function Util.CountKeys(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

-- Shallow copy.
function Util.Copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- Returns the key of the smallest numeric value in a { key = number } map.
-- Ties are broken by Enums.TeamOrder to stay deterministic.
function Util.MinKeyByOrder(map, order)
    local bestKey, bestVal
    for _, key in ipairs(order) do
        local v = map[key]
        if v ~= nil and (bestVal == nil or v < bestVal) then
            bestKey, bestVal = key, v
        end
    end
    return bestKey, bestVal
end

-- Format seconds as MM:SS.
function Util.FormatTime(sec)
    sec = math.max(0, math.floor(sec))
    return string.format('%02d:%02d', math.floor(sec / 60), sec % 60)
end
