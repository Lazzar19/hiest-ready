script_name('heist_ready')
script_description('Prikazuje dostupnost pljacke, porta i wanted tajmer.')

local logic = require('heist_ready')

local overlay_font = nil
local overlay_visible = true
local wanted_state = logic.new_wanted()
local heist_state = logic.new_heist()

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

local function handle_bsrob(arg)
    local command = string.lower(trim(arg))

    if command == 'banka' or command == 'zlatara' then
        logic.start_heist(heist_state, command, os.time())
        if command == 'banka' then
            sampAddChatMessage('heist_ready: tajmer pljacke banke je pokrenut.', 0xE8C547)
        else
            sampAddChatMessage('heist_ready: tajmer pljacke zlatare je pokrenut.', 0xE8C547)
        end
        return
    end

    if command == 'reset' then
        logic.reset_heist(heist_state)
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
    sampRegisterChatCommand('bstajmer', toggle_overlay)
    sampRegisterChatCommand('bsrob', handle_bsrob)
    sampAddChatMessage('heist_ready: skripta je ucitana.', 0xE8C547)

    while true do
        wait(0)
        logic.update_wanted(wanted_state, storeWantedLevel(PLAYER_HANDLE), os.time())
        if overlay_visible then
            draw_overlay()
        end
    end
end
