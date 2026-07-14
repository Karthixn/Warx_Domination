-- bridge/framework.lua  (shared)
-- Framework detection. wx_dominion is standalone-first: it has NO hard dependency on
-- any framework and stores its own identity (license) + data. This module simply
-- detects whether ESX / QBCore / QBox is present so the server bridge can hook the
-- correct "player loaded" event and pull identity gracefully.
--
-- Runs on client and server (GetResourceState is available on both).

DomFramework = { _name = nil }

-- Detect (lazily, cached once a framework is found). Called after other resources
-- have had a chance to start, so ordering in server.cfg does not matter.
function DomFramework.Get()
    if DomFramework._name and DomFramework._name ~= 'standalone' then
        return DomFramework._name
    end

    local name = 'standalone'
    if GetResourceState('es_extended') == 'started' then
        name = 'esx'
    elseif GetResourceState('qbx_core') == 'started' then
        name = 'qbox'
    elseif GetResourceState('qb-core') == 'started' then
        name = 'qb'
    end

    DomFramework._name = name
    return name
end

-- Human-readable label for logs.
function DomFramework.Label()
    local n = DomFramework.Get()
    return ({
        esx        = 'ESX',
        qb         = 'QBCore',
        qbox       = 'QBox',
        standalone = 'Standalone',
    })[n] or n
end
