fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'windshield_tickets'
author 'Bob_Lawyer'
description 'Parking tickets that officers leave on the windshield. ESX / QBCore / Qbox / Standalone. No database needed.'
version '1.0.0'

dependency 'ox_lib'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/logic.lua',
}

server_scripts {
    'server/bridge.lua',
    'server/hooks.lua',
    'server/storage.lua',
    'server/main.lua',
}

client_scripts {
    'client/bridge.lua',
    'client/main.lua',
}
