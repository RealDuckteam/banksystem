local offen, laedt = false, false

local function schliessen()
    offen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ typ = 'zu' })
end

CreateThread(function()
    while true do
        local abstand = DistanzZurBank(GetEntityCoords(PlayerPedId()))
        local pause = 700
        if offen and abstand > 2.5 then schliessen() end
        if not offen and not laedt and abstand < 2.0 then
            pause = 0
            ESX.ShowHelpNotification('Drücke ~INPUT_CONTEXT~, um dein Konto zu öffnen.')
            if IsControlJustReleased(0, 38) then
                laedt = true
                ESX.TriggerServerCallback('schalterbank:konto', function(konto)
                    laedt = false
                    if konto.fehler then return ESX.ShowNotification(konto.fehler) end
                    if DistanzZurBank(GetEntityCoords(PlayerPedId())) >= 2.0 then return end
                    offen = true
                    SetNuiFocus(true, true)
                    SendNUIMessage({ typ = 'auf', konto = konto })
                end, 'ansehen')
            end
        end
        Wait(pause)
    end
end)

RegisterNUICallback('buchen', function(daten, antwort)
    if not offen then return antwort({ fehler = 'Schalter geschlossen.' }) end
    ESX.TriggerServerCallback('schalterbank:konto', antwort, daten.aktion, daten.betrag)
end)

RegisterNUICallback('zu', function(_, antwort)
    schliessen()
    antwort({})
end)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() and offen then SetNuiFocus(false, false) end
end)
