script_name('heist_ready')
script_description('Prikazuje dostupnost pljacke, porta i wanted tajmer.')

local overlay_font = nil
local overlay_visible = true

local overlay_lines = {
    'Pljacka banke je moguca',
    'Pljacka zlatare je moguca',
    'Port je moguc'
}

local function draw_overlay()
    local screen_w, screen_h = getScreenResolution()
    local padding = 10
    local line_height = 18
    local box_width = 230
    local box_height = padding * 2 + line_height * #overlay_lines
    local box_x = screen_w - box_width - 20
    local box_y = math.floor(screen_h * 0.28)

    renderDrawBox(box_x, box_y, box_width, box_height, 0xAA000000)

    for i, line in ipairs(overlay_lines) do
        local text_y = box_y + padding + (i - 1) * line_height
        renderFontDrawText(overlay_font, line, box_x + padding, text_y, 0xFFE8C547)
    end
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
    sampAddChatMessage('heist_ready: skripta je ucitana.', 0xE8C547)

    while true do
        wait(0)
        if overlay_visible then
            draw_overlay()
        end
    end
end
