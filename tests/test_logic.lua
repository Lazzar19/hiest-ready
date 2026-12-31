package.path = 'moonloader/lib/?.lua;' .. package.path

local logic = require('heist_ready')

local failed = 0
local passed = 0

local function assert_eq(actual, expected, name)
    if actual ~= expected then
        failed = failed + 1
        print('FAIL ' .. name .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
    else
        passed = passed + 1
        print('OK   ' .. name)
    end
end

local function remaining_text(state, now)
    return logic.format_mmss(logic.wanted_remaining(state, now))
end

do
    local state = logic.new_wanted()
    local now = 1000
    logic.update_wanted(state, 1, now)
    assert_eq(remaining_text(state, now), '05:00', '1 zvezdica krece od 05:00')
end

do
    local state = logic.new_wanted()
    local now = 1000
    logic.update_wanted(state, 3, now)
    assert_eq(remaining_text(state, now), '15:00', '3 zvezdice krecu od 15:00')
end

do
    local state = logic.new_wanted()
    local now = 1000
    logic.update_wanted(state, 2, now)
    now = now + 3 * 60
    assert_eq(remaining_text(state, now), '07:00', 'posle 3 minuta ostaje 07:00')
    logic.update_wanted(state, 3, now)
    assert_eq(remaining_text(state, now), '12:00', 'nova zvezdica dodaje 5 minuta')
end

do
    local state = logic.new_wanted()
    local now = 1000
    logic.update_wanted(state, 3, now)
    logic.update_wanted(state, 0, now + 10)
    assert_eq(state.stars, 0, 'pad wanted-a na 0 gasi zvezdice')
    assert_eq(logic.wanted_remaining(state, now + 10), 0, 'pad wanted-a na 0 gasi tajmer')
end

do
    local state = logic.new_wanted()
    local now = 1000
    logic.update_wanted(state, 3, now)
    now = now + 60
    logic.update_wanted(state, 2, now)
    assert_eq(remaining_text(state, now), '10:00', 'pad sa 3 na 2 uskladi na 10:00')
end

print('')
print(string.format('Proslo: %d  Palo: %d', passed, failed))

if failed > 0 then
    os.exit(1)
end
