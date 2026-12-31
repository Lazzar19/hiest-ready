local M = {}

M.STAR_SECONDS = 5 * 60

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

return M
