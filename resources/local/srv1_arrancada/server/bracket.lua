-- server/bracket.lua — formação de chave. Só decide pareamento; não toca no banco.

Bracket = {}

function Bracket.shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

-- Retorna { { a = entry, b = entry|nil }, ... }
function Bracket.pair(entries)
    local list = {}
    for _, e in ipairs(entries) do list[#list + 1] = e end
    Bracket.shuffle(list)

    local out = {}
    for i = 1, #list, 2 do
        out[#out + 1] = { a = list[i], b = list[i + 1] }
    end
    return out
end

function Bracket.solo(entries)
    local out = {}
    for _, e in ipairs(entries) do
        out[#out + 1] = { a = e, b = nil }
    end
    return out
end
