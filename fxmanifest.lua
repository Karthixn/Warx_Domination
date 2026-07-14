fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'wx_dominion'
author 'WAR-X'
description 'WAR-X: DOMINION — 24/7 three-team competitive PvP with periodic Warzone control-zone events'
version '0.1.0'

dependencies {
    'oxmysql',
    'ox_lib',
}

shared_scripts {
    '@ox_lib/init.lua',
    'shared/enums.lua',
    'shared/util.lua',
    'bridge/framework.lua',
    'config/config.lua',
    'config/weapons.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/state.lua',
    'server/persistence.lua',
    'server/bridge.lua',
    'server/teams.lua',
    'server/main.lua',
}

client_scripts {
    'client/main.lua',
    'client/team.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/css/teamselect.css',
    'html/js/teamselect.js',
}
