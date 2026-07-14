-- client/team.lua
-- Team-select NUI bridge. Opens the vanilla-JS selector, forwards the choice to the
-- server, and relays accept/reject results back into the UI.

local isOpen = false

local function setNui(open)
    isOpen = open
    SetNuiFocus(open, open)
    SendNUIMessage({ action = 'teamselect', payload = { open = open } })
end

-- Open the selector with live team counts.
RegisterNetEvent('dom:cl:openTeamSelect', function(counts)
    SendNUIMessage({
        action  = 'teamselect',
        payload = {
            open   = true,
            counts = counts or {},
            teams  = {
                { key = 'blue',  label = Config.Teams.blue.label,  color = Config.Teams.blue.color  },
                { key = 'green', label = Config.Teams.green.label, color = Config.Teams.green.color },
                { key = 'red',   label = Config.Teams.red.label,   color = Config.Teams.red.color   },
            },
        },
    })
    isOpen = true
    SetNuiFocus(true, true)
end)

-- Player clicked a team in the NUI.
RegisterNUICallback('selectTeam', function(data, cb)
    TriggerServerEvent('dom:sv:selectTeam', { team = data.team })
    cb({ ok = true })
end)

-- Server accepted the selection → close UI.
function DomTeamSelectAccepted()
    if not isOpen then return end
    setNui(false)
end

-- Server rejected the selection → keep UI open, show reason.
function DomTeamSelectRejected(reason)
    SendNUIMessage({ action = 'teamselectError', payload = { reason = reason } })
    -- Ensure focus is retained so the player can retry.
    if not isOpen then
        isOpen = true
        SetNuiFocus(true, true)
    end
end
