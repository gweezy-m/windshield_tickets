-- Client UI: notifications, menus and target (ox_lib is required).
ClientBridge = {}

local function started(resource)
    return GetResourceState(resource) == 'started'
end

function ClientBridge.Notify(message, kind)
    lib.notify({ title = Config.Locale.menu_title, description = message, type = kind or 'inform', icon = 'receipt', iconColor = kind == 'error' and '#e03131' or '#f76707', duration = 7000 })
end

-- Asks the officer for a reason and a note. Returns reasonKey, note (or nil if cancelled).
function ClientBridge.AskTicket()
    local options = {}
    for i, reason in ipairs(Config.Reasons) do
        options[i] = { value = reason.key, label = ('%s ($%s)'):format(reason.label, reason.fine) }
    end
    local fields = {
        { type = 'select', label = Config.Locale.menu_reason, options = options, required = true, icon = 'receipt' },
    }
    if Config.AllowNote then
        fields[2] = { type = 'input', label = Config.Locale.menu_note, max = Config.MaxNoteLength, icon = 'pen' }
    end
    local result = lib.inputDialog(Config.Locale.menu_write_title, fields)
    if not result or not result[1] then return nil end
    return result[1], result[2]
end

-- Shows the player's tickets. Picking one pays it.
function ClientBridge.ShowTickets(list, standalone, onPay)
    local L = Config.Locale
    local options = {}
    for _, t in ipairs(list) do
        local when = t.late and L.late or L.due_in:format(t.hoursLeft)
        local lines = { ('%s  |  %s  |  %s'):format(t.plate, when, t.officerName) }
        if t.note then lines[#lines + 1] = '"' .. t.note .. '"' end
        options[#options + 1] = {
            title = ('$%s  -  %s'):format(t.fine, t.reason),
            description = table.concat(lines, '\n'),
            icon = t.late and 'triangle-exclamation' or 'receipt',
            iconColor = t.late and '#e03131' or '#f76707',
            arrow = true,
            metadata = { { label = standalone and L.menu_dismiss or L.menu_pay:format(t.fine), value = '#' .. t.id } },
            onSelect = function() onPay(t.id) end,
        }
    end
    if #options == 0 then
        options[1] = { title = L.no_tickets, icon = 'circle-check', iconColor = '#2f9e44', readOnly = true }
    end
    lib.registerContext({ id = 'windshield_tickets_list', title = L.menu_title, options = options })
    lib.showContext('windshield_tickets_list')
end

-- Adds "Write parking ticket" to every vehicle for the allowed jobs.
function ClientBridge.AddTarget(onSelect)
    if not Config.UseTarget then return end
    local jobs = {}
    for job, grade in pairs(Config.Jobs) do jobs[job] = grade end

    if started('ox_target') then
        exports.ox_target:addGlobalVehicle({
            {
                name = 'windshield_tickets:write',
                icon = 'fa-solid fa-receipt',
                label = Config.Locale.target_label,
                groups = jobs,
                distance = Config.TargetDistance,
                onSelect = function(data) onSelect(data.entity) end,
            },
        })
    elseif started('qb-target') then
        exports['qb-target']:AddGlobalVehicle({
            options = {
                {
                    icon = 'fas fa-receipt',
                    label = Config.Locale.target_label,
                    job = jobs,
                    action = function(entity) onSelect(entity) end,
                },
            },
            distance = Config.TargetDistance,
        })
    end
end

function ClientBridge.RemoveTarget()
    if started('ox_target') then
        exports.ox_target:removeGlobalVehicle('windshield_tickets:write')
    elseif started('qb-target') then
        exports['qb-target']:RemoveGlobalVehicle(Config.Locale.target_label)
    end
end
