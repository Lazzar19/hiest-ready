local M = {}

M.STAR_SECONDS = 5 * 60
M.BANK_SECONDS = 30 * 60
M.CROSS_SECONDS = 10 * 60
M.PORT_SECONDS = 5 * 60

function M.new_wanted()
    return {
        stars = 0,
        ends_at = nil
    }
end

function M.format_mmss(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60
    return string.format('%02d:%02d', minutes, secs)
end

function M.wanted_remaining(state, now)
    if state.stars <= 0 or state.ends_at == nil then
        return 0
    end
    return math.max(0, state.ends_at - now)
end

function M.update_wanted(state, stars, now)
    stars = tonumber(stars) or 0
    if stars < 0 then
        stars = 0
    end

    if stars == 0 then
        state.stars = 0
        state.ends_at = nil
        return state
    end

    if state.stars == 0 then
        state.stars = stars
        state.ends_at = now + stars * M.STAR_SECONDS
        return state
    end

    if stars > state.stars then
        local remaining = M.wanted_remaining(state, now)
        local added = (stars - state.stars) * M.STAR_SECONDS
        state.stars = stars
        state.ends_at = now + remaining + added
        return state
    end

    if stars < state.stars then
        state.stars = stars
        state.ends_at = now + stars * M.STAR_SECONDS
        return state
    end

    return state
end

function M.new_heist()
    return {
        bank_started_at = nil,
        jewelry_started_at = nil,
        last_started_at = nil
    }
end

function M.start_heist(state, location, now)
    if location == 'banka' then
        state.bank_started_at = now
    elseif location == 'zlatara' then
        state.jewelry_started_at = now
    else
        return false
    end

    state.last_started_at = now
    return true
end

function M.reset_heist(state)
    state.bank_started_at = nil
    state.jewelry_started_at = nil
    state.last_started_at = nil
    return state
end

local function still_blocked(started_at, duration, now)
    return started_at ~= nil and now < started_at + duration
end

local HEIST_CITIES = {
    Beogradu = true,
    Sarajevu = true,
    Zagrebu = true
}

function M.normalize_chat_line(line)
    local text = tostring(line or '')
    text = text:gsub('\r', '')
    text = text:gsub('^%[%d%d:%d%d:%d%d%]%s*', '')
    text = text:gsub('%{%x%x%x%x%x%x%}', '')
    text = text:gsub('^%s+', ''):gsub('%s+$', '')
    return text
end

function M.is_player_chat(line)
    local text = M.normalize_chat_line(line)
    if text:match('^%[') then
        return false
    end
    if text:match('^[^:]+:%s') then
        return true
    end
    return false
end

function M.parse_heist_event(line)
    local text = M.normalize_chat_line(line)
    if text == '' or M.is_player_chat(text) then
        return nil, false
    end

    local bank_city = text:match('^%[VESTI IZ MINISTARSTVA%] U toku je pljacka banke u (%a+)%. Molimo gradjane da se udalje!$')
    if bank_city and HEIST_CITIES[bank_city] then
        return 'banka', false
    end

    local jewelry_city = text:match('^%[VESTI IZ MINISTARSTVA%] U toku je pljacka zlatar[ae] u (%a+)%.')
    if jewelry_city and HEIST_CITIES[jewelry_city] then
        return 'zlatara', false
    end

    if text:match('^%[VANREDNE VESTI%] Banka je opljackana, ukradeno je %$%d+!$') then
        return nil, false
    end
    if text:match('^%[VANREDNE VESTI%] Zlatara je opljackana, ukradeno je 950 grama zlata!$') then
        return nil, false
    end

    local candidate = text:find('VESTI IZ MINISTARSTVA', 1, true)
        or text:find('VANREDNE VESTI', 1, true)
        or text:find('pljacka', 1, true)
        or text:find('opljackana', 1, true)
    return nil, candidate ~= nil
end

local function encode_timestamp(value)
    if value == nil then
        return ''
    end
    return tostring(value)
end

local function decode_timestamp(value)
    if value == nil or value == '' then
        return nil
    end
    return tonumber(value)
end

function M.encode_heist_state(state)
    return table.concat({
        'bank_started_at=' .. encode_timestamp(state.bank_started_at),
        'jewelry_started_at=' .. encode_timestamp(state.jewelry_started_at),
        'last_started_at=' .. encode_timestamp(state.last_started_at)
    }, '\n') .. '\n'
end

function M.decode_heist_state(text)
    local state = M.new_heist()
    if text == nil or text == '' then
        return state
    end

    for line in string.gmatch(text, '[^\r\n]+') do
        local key, value = line:match('^([%w_]+)=(.*)$')
        if key == 'bank_started_at' then
            state.bank_started_at = decode_timestamp(value)
        elseif key == 'jewelry_started_at' then
            state.jewelry_started_at = decode_timestamp(value)
        elseif key == 'last_started_at' then
            state.last_started_at = decode_timestamp(value)
        end
    end

    return state
end

function M.heist_signals(state, now)
    local bank_ready = true
    local jewelry_ready = true
    local port_ready = true

    if still_blocked(state.bank_started_at, M.BANK_SECONDS, now) then
        bank_ready = false
    end
    if still_blocked(state.bank_started_at, M.CROSS_SECONDS, now) then
        jewelry_ready = false
    end

    if still_blocked(state.jewelry_started_at, M.BANK_SECONDS, now) then
        jewelry_ready = false
    end
    if still_blocked(state.jewelry_started_at, M.CROSS_SECONDS, now) then
        bank_ready = false
    end

    if still_blocked(state.last_started_at, M.PORT_SECONDS, now) then
        port_ready = false
    end

    return {
        bank = bank_ready,
        jewelry = jewelry_ready,
        port = port_ready
    }
end

return M
