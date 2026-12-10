local zuletzt = {}

local function fehler(text)
    return { fehler = text }
end

local function gueltigBis(charakter)
    local schluessel = 'karte:ablauf:' .. charakter
    local ablauf = GetResourceKvpString(schluessel)
    if ablauf then return ablauf end

    local heute = os.date('!*t')
    ablauf = ('%02d/%02d'):format(heute.month, (heute.year + 4) % 100)
    SetResourceKvp(schluessel, ablauf)
    return ablauf
end

ESX.RegisterServerCallback('schalterbank:konto', function(source, antwort, aktion, betrag)
    local ped = GetPlayerPed(source)
    if ped == 0 or DistanzZurBank(GetEntityCoords(ped)) > 3.0 then
        return antwort(fehler('Du bist nicht am Schalter.'))
    end

    local spieler = ESX.GetPlayerFromId(source)
    if not spieler then return antwort(fehler('Konto nicht verfügbar.')) end

    if aktion ~= 'ansehen' then
        if aktion ~= 'einzahlen' and aktion ~= 'auszahlen' then
            return antwort(fehler('Unbekannter Vorgang.'))
        end
        if type(betrag) ~= 'number' or not (betrag >= 1 and betrag <= 1000000 and betrag % 1 == 0) then
            return antwort(fehler('Gib einen ganzen Betrag zwischen 1 und 1.000.000 Euro ein.'))
        end

        local jetzt = GetGameTimer()
        if zuletzt[source] and jetzt - zuletzt[source] < 500 then
            return antwort(fehler('Bitte warte einen Moment.'))
        end
        zuletzt[source] = jetzt

        local von, nach = 'money', 'bank'
        if aktion == 'auszahlen' then von, nach = nach, von end
        if spieler.getAccount(von).money < betrag then
            return antwort(fehler(von == 'money' and 'Nicht genug Bargeld.' or 'Dein Guthaben reicht nicht aus.'))
        end
        spieler.removeAccountMoney(von, betrag, 'Bankschalter')
        spieler.addAccountMoney(nach, betrag, 'Bankschalter')
    end

    local konto = {
        bank = spieler.getAccount('bank').money,
        bar = spieler.getAccount('money').money
    }
    if aktion == 'ansehen' then
        local vorname = spieler.get('firstName') or ''
        local nachname = spieler.get('lastName') or ''
        konto.inhaber = (vorname .. ' ' .. nachname):match('^%s*(.-)%s*$')
        local charakter = spieler.getIdentifier()
        konto.kartenende = ('%04d'):format(GetHashKey(charakter) % 10000)
        konto.gueltigBis = gueltigBis(charakter)
    end
    antwort(konto)
end)

AddEventHandler('playerDropped', function() zuletzt[source] = nil end)
