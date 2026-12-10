fx_version 'cerulean'
game 'gta5'

dependencies { 'es_extended', '/onesync' }
shared_scripts { '@es_extended/imports.lua', 'filialen.lua' }
client_script 'client.lua'
server_script 'server.lua'

ui_page 'web/index.html'
files { 'web/index.html', 'web/bank.css', 'web/bank.js', 'web/fonts/Manrope.ttf' }
