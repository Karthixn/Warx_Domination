-- server/bridge.lua
-- Server-side framework adapter. Normalizes identity and provides an extra,
-- framework-native hydration trigger on top of the standalone client handshake.
--
-- Design: the primary hydration path is always the standalone 'dom:sv:clientReady'
-- event (works on ANY server). The framework "player loaded" events registered here
-- are a redundant safety net so hydration also fires at the framework's natural
-- ready moment. Both paths funnel through the same guarded hydrate() in main.lua.

Bridge = {}

-- Resolve identity from native identifiers (identical across ESX / QBCore / QBox,
-- all of which key on the Rockstar `license:` identifier).
function Bridge.GetIdentifiers(src)
    local license = GetPlayerIdentifierByType(src, 'license')
    local discord = GetPlayerIdentifierByType(src, 'discord')
    return {
        license = license or ('license:unknown_%d'):format(src),
        discord = discord and discord:gsub('discord:', '') or '',
        name    = GetPlayerName(src) or 'Unknown',
    }
end

-- Register a hydration callback fn(src) against every framework's player-loaded
-- event. Handlers for absent frameworks simply never fire, so this is safe to call
-- unconditionally on a standalone server (no hard dependency).
function Bridge.OnPlayerReady(fn)
    -- ESX passes (playerId, xPlayer); source is not reliable in this handler.
    AddEventHandler('esx:playerLoaded', function(playerId)
        fn(playerId)
    end)

    -- QBCore / QBox fire net events; source is the player.
    RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
        fn(source)
    end)
    RegisterNetEvent('qbx_core:server:onPlayerLoaded', function()
        fn(source)
    end)
end

-- Log the detected framework once at boot.
function Bridge.Announce()
    Dom.Log('bridge', ('framework detected: %s'):format(DomFramework.Label()))
end
