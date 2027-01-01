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

do
    local state = logic.new_heist()
    local signals = logic.heist_signals(state, 1000)
    assert_eq(signals.bank, true, 'pocetno stanje: banka je moguca')
    assert_eq(signals.jewelry, true, 'pocetno stanje: zlatara je moguca')
    assert_eq(signals.port, true, 'pocetno stanje: port je moguc')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    local signals = logic.heist_signals(state, now)
    assert_eq(signals.bank, false, '/bsrob banka sakrije banku')
    assert_eq(signals.jewelry, false, '/bsrob banka sakrije zlataru na 10 minuta')
    assert_eq(signals.port, false, '/bsrob banka sakrije port na 5 minuta')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'zlatara', now)
    local signals = logic.heist_signals(state, now)
    assert_eq(signals.jewelry, false, '/bsrob zlatara sakrije zlataru')
    assert_eq(signals.bank, false, '/bsrob zlatara sakrije banku na 10 minuta')
    assert_eq(signals.port, false, '/bsrob zlatara sakrije port na 5 minuta')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    local signals = logic.heist_signals(state, now + 5 * 60)
    assert_eq(signals.port, true, 'posle 5 minuta port se vrati')
    assert_eq(signals.bank, false, 'posle 5 minuta banka ostaje sakrivena')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    local signals = logic.heist_signals(state, now + 10 * 60)
    assert_eq(signals.jewelry, true, 'posle 10 minuta od banke zlatara se vrati')
    assert_eq(signals.bank, false, 'posle 10 minuta banka ostaje sakrivena')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    local signals = logic.heist_signals(state, now + 30 * 60)
    assert_eq(signals.bank, true, 'posle 30 minuta banka se vrati')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    logic.start_heist(state, 'zlatara', now + 11 * 60)
    local signals = logic.heist_signals(state, now + 11 * 60 + 4 * 60)
    assert_eq(signals.port, false, 'druga pljacka drzi port sakriven 5 minuta od poslednje')
    signals = logic.heist_signals(state, now + 11 * 60 + 5 * 60)
    assert_eq(signals.port, true, 'port se vrati 5 minuta posle poslednje pljacke')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    logic.reset_heist(state)
    local signals = logic.heist_signals(state, now)
    assert_eq(signals.bank, true, '/bsrob reset vrati banku')
    assert_eq(signals.jewelry, true, '/bsrob reset vrati zlataru')
    assert_eq(signals.port, true, '/bsrob reset vrati port')
end

do
    local location = logic.parse_heist_event('[VESTI IZ MINISTARSTVA] U toku je pljacka banke u Zagrebu. Molimo gradjane da se udalje!')
    assert_eq(location, 'banka', 'pocetak pljacke banke u Zagrebu')
    location = logic.parse_heist_event('[VESTI IZ MINISTARSTVA] U toku je pljacka banke u Beogradu. Molimo gradjane da se udalje!')
    assert_eq(location, 'banka', 'pocetak pljacke banke u Beogradu')
    location = logic.parse_heist_event('[VESTI IZ MINISTARSTVA] U toku je pljacka banke u Sarajevu. Molimo gradjane da se udalje!')
    assert_eq(location, 'banka', 'pocetak pljacke banke u Sarajevu')
end

do
    local location = logic.parse_heist_event('[12:00:00] [VESTI IZ MINISTARSTVA] U toku je pljacka banke u Zagrebu. Molimo gradjane da se udalje!')
    assert_eq(location, 'banka', 'chatlog vreme ne smeta prepoznavanju banke')
end

do
    local location = logic.parse_heist_event('[VANREDNE VESTI] Banka je opljackana, ukradeno je $151515!')
    assert_eq(location, nil, 'kraj pljacke banke ne pokrece tajmer')
    location = logic.parse_heist_event('[VANREDNE VESTI] Zlatara je opljackana, ukradeno je 950 grama zlata!')
    assert_eq(location, nil, 'kraj pljacke zlatara ne pokrece tajmer')
end

do
    local location = logic.parse_heist_event('Igrac_Test[12]: [VESTI IZ MINISTARSTVA] U toku je pljacka banke u Zagrebu. Molimo gradjane da se udalje!')
    assert_eq(location, nil, 'poruka igraca ne pokrece tajmer')
    location = logic.parse_heist_event('Igrac_Test: hajde pljacka banke')
    assert_eq(location, nil, 'obicna poruka igraca ne pokrece tajmer')
end

do
    local location = logic.parse_heist_event('[VESTI IZ MINISTARSTVA] U toku je pljacka zlatare u Zagrebu. Molimo gradjane da se udalje!')
    assert_eq(location, 'zlatara', 'ocekivani pocetak pljacke zlatara')
end

do
    local location, candidate = logic.parse_heist_event('[VESTI IZ MINISTARSTVA] Policija je izasla na teren.')
    assert_eq(location, nil, 'nepoznata vest ne pokrece tajmer')
    assert_eq(candidate, true, 'nepoznata vest ide u /bslog kandidate')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    local loaded = logic.decode_heist_state(logic.encode_heist_state(state))
    local signals = logic.heist_signals(loaded, now + 60)
    assert_eq(loaded.bank_started_at, now, 'sacuvano vreme banke se ucita')
    assert_eq(signals.bank, false, 'posle ucitavanja banka ostaje sakrivena')
    assert_eq(signals.jewelry, false, 'posle ucitavanja zlatara ostaje sakrivena')
    assert_eq(signals.port, false, 'posle ucitavanja port ostaje sakriven')
end

do
    local state = logic.new_heist()
    local now = 1000
    logic.start_heist(state, 'banka', now)
    local loaded = logic.decode_heist_state(logic.encode_heist_state(state))
    local signals = logic.heist_signals(loaded, now + 5 * 60)
    assert_eq(signals.port, true, 'posle ucitavanja port se vrati kad istekne 5 minuta')
    signals = logic.heist_signals(loaded, now + 10 * 60)
    assert_eq(signals.jewelry, true, 'posle ucitavanja zlatara se vrati kad istekne 10 minuta')
    signals = logic.heist_signals(loaded, now + 30 * 60)
    assert_eq(signals.bank, true, 'posle ucitavanja banka se vrati kad istekne 30 minuta')
end

do
    local loaded = logic.decode_heist_state('')
    local signals = logic.heist_signals(loaded, 1000)
    assert_eq(signals.bank, true, 'prazan fajl ostavlja banku mogucu')
    assert_eq(signals.jewelry, true, 'prazan fajl ostavlja zlataru mogucu')
    assert_eq(signals.port, true, 'prazan fajl ostavlja port moguc')
end

print('')
print(string.format('Proslo: %d  Palo: %d', passed, failed))

if failed > 0 then
    os.exit(1)
end
