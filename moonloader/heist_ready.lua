script_name('heist_ready')
script_description('Prikazuje dostupnost pljacke, porta i wanted tajmer.')

local logic = require('heist_ready')

local overlay_font = nil
local overlay_visible = true
local wanted_state = logic.new_wanted()
local heist_state = logic.new_heist()
local chat_candidates = {}
local chatlog_path = nil
local chatlog_pos = 0
local use_chatlog = false
local last_chatlog_poll = 0
local state_path = nil

local function current_overlay_lines()
    local lines = {}
    local signals = logic.heist_signals(heist_state, os.time())

    if signals.bank then
        table.insert(lines, 'Pljacka banke je moguca')
    end
    if signals.jewelry then
        table.insert(lines, 'Pljacka zlatare je moguca')
    end
    if signals.port then
        table.insert(lines, 'Port je moguc')
    end

    if wanted_state.stars > 0 then
        local remaining = logic.wanted_remaining(wanted_state, os.time())
        table.insert(lines, 'Wanted: ' .. logic.format_mmss(remaining))
    end

    return lines
end

local function draw_overlay()
    local lines = current_overlay_lines()
    local screen_w, screen_h = getScreenResolution()
    local padding = 10
    local line_height = 18
    local box_width = 230
    local box_height = padding * 2 + line_height * #lines
    local box_x = screen_w - box_width - 20
    local box_y = math.floor(screen_h * 0.28)

    if #lines == 0 then
        return
    end

    renderDrawBox(box_x, box_y, box_width, box_height, 0xAA000000)

    for i, line in ipairs(lines) do
        local text_y = box_y + padding + (i - 1) * line_height
        renderFontDrawText(overlay_font, line, box_x + padding, text_y, 0xFFE8C547)
    end
end

local function trim(text)
    return (tostring(text or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function remember_candidate(line)
    table.insert(chat_candidates, line)
    if #chat_candidates > 15 then
        table.remove(chat_candidates, 1)
    end
end

local function save_heist_state()
    if state_path == nil then
        return
    end

    local file = io.open(state_path, 'w')
    if not file then
        return
    end

    file:write(logic.encode_heist_state(heist_state))
    file:close()
end

local function load_heist_state()
    local dir = getWorkingDirectory() .. '\\config'
    if not doesDirectoryExist(dir) then
        createDirectory(dir)
    end

    state_path = dir .. '\\heist_ready.ini'
    local file = io.open(state_path, 'r')
    if not file then
        return
    end

    local text = file:read('*a')
    file:close()
    heist_state = logic.decode_heist_state(text)
end

local function handle_chat_line(line)
    local location, candidate = logic.parse_heist_event(line)
    if location then
        logic.start_heist(heist_state, location, os.time())
        save_heist_state()
        if location == 'banka' then
            sampAddChatMessage('heist_ready: prepoznata pljacka banke.', 0xE8C547)
        else
            sampAddChatMessage('heist_ready: prepoznata pljacka zlatare.', 0xE8C547)
        end
        return
    end

    if candidate then
        remember_candidate(logic.normalize_chat_line(line))
    end
end

local function resolve_chatlog_path()
    local home = os.getenv('USERPROFILE') or os.getenv('HOME') or ''
    return home .. '\\Documents\\GTA San Andreas User Files\\SAMP\\chatlog.txt'
end

local function init_chatlog()
    chatlog_path = resolve_chatlog_path()
    local file = io.open(chatlog_path, 'r')
    if not file then
        return
    end

    file:seek('end')
    chatlog_pos = file:seek()
    file:close()
end

local function poll_chatlog()
    if not use_chatlog or chatlog_path == nil then
        return
    end

    local now = os.clock()
    if now - last_chatlog_poll < 0.5 then
        return
    end
    last_chatlog_poll = now

    local file = io.open(chatlog_path, 'r')
    if not file then
        return
    end

    file:seek('set', chatlog_pos)
    for line in file:lines() do
        handle_chat_line(line)
    end
    chatlog_pos = file:seek()
    file:close()
end

local function handle_bslog()
    if #chat_candidates == 0 then
        sampAddChatMessage('heist_ready: nema kandidata za pljacku.', 0xE8C547)
        return
    end

    sampAddChatMessage('heist_ready: kandidati iz chata:', 0xE8C547)
    for i, line in ipairs(chat_candidates) do
        sampAddChatMessage(string.format('%d. %s', i, line), 0xE8C547)
    end
end

local function handle_bsrob(arg)
    local command = string.lower(trim(arg))

    if command == 'banka' or command == 'zlatara' then
        logic.start_heist(heist_state, command, os.time())
        save_heist_state()
        if command == 'banka' then
            sampAddChatMessage('heist_ready: tajmer pljacke banke je pokrenut.', 0xE8C547)
        else
            sampAddChatMessage('heist_ready: tajmer pljacke zlatare je pokrenut.', 0xE8C547)
        end
        return
    end

    if command == 'reset' then
        logic.reset_heist(heist_state)
        save_heist_state()
        sampAddChatMessage('heist_ready: signali za pljacku i port su vraceni.', 0xE8C547)
        return
    end

    sampAddChatMessage('heist_ready: koristi /bsrob banka, /bsrob zlatara ili /bsrob reset.', 0xE8C547)
end

local function toggle_overlay()
    overlay_visible = not overlay_visible
    if overlay_visible then
        sampAddChatMessage('heist_ready: overlay je ukljucen.', 0xE8C547)
    else
        sampAddChatMessage('heist_ready: overlay je iskljucen.', 0xE8C547)
    end
end

function main()
    while not isSampAvailable() do
        wait(100)
    end

    overlay_font = renderCreateFont('Arial', 10, 5)
    load_heist_state()
    sampRegisterChatCommand('bstajmer', toggle_overlay)
    sampRegisterChatCommand('bsrob', handle_bsrob)
    sampRegisterChatCommand('bslog', handle_bslog)

    local sampev_ok, sampev = pcall(require, 'samp.events')
    if sampev_ok and sampev then
        function sampev.onServerMessage(_, text)
            handle_chat_line(text)
        end
    else
        use_chatlog = true
        init_chatlog()
    end

    sampAddChatMessage('heist_ready: skripta je ucitana.', 0xE8C547)

    while true do
        wait(0)
        logic.update_wanted(wanted_state, storeWantedLevel(PLAYER_HANDLE), os.time())
        poll_chatlog()
        if overlay_visible then
            draw_overlay()
        end
    end
end
