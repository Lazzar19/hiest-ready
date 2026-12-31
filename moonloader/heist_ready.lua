script_name('heist_ready')
script_description('Prikazuje dostupnost pljacke, porta i wanted tajmer.')

function main()
    while not isSampAvailable() do
        wait(100)
    end

    sampAddChatMessage('heist_ready: skripta je ucitana.', 0xE8C547)

    while true do
        wait(1000)
    end
end
