-- Pure helper functions. No game natives here, so they can be unit tested.
TicketLogic = {}

function TicketLogic.NormalizePlate(plate)
    if type(plate) ~= 'string' then return nil end
    plate = plate:gsub('^%s+', ''):gsub('%s+$', ''):upper()
    if plate == '' then return nil end
    return plate
end

-- Accepts a reason key ('hydrant') or its number in Config.Reasons (3 or '3').
function TicketLogic.FindReason(reasons, value)
    local index = tonumber(value)
    if index and reasons[index] then return reasons[index] end
    for _, reason in ipairs(reasons) do
        if reason.key == value then return reason end
    end
    return nil
end

function TicketLogic.SanitizeNote(note, maxLength)
    if type(note) ~= 'string' then return nil end
    note = note:gsub('[%c<>]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if note == '' then return nil end
    if #note > maxLength then note = note:sub(1, maxLength) end
    return note
end

function TicketLogic.NewTicket(data, now, dueHours)
    return {
        id = data.id,
        plate = data.plate,
        reason = data.reason.label,
        fine = math.floor(data.reason.fine),
        note = data.note,
        officer = data.officerId,
        officerName = data.officerName,
        issued = now,
        due = now + math.floor(dueHours * 3600),
    }
end

function TicketLogic.IsLate(ticket, now)
    return now > ticket.due
end

function TicketLogic.CurrentFine(ticket, now, lateMultiplier)
    if TicketLogic.IsLate(ticket, now) then
        return math.floor(ticket.fine * lateMultiplier + 0.5)
    end
    return ticket.fine
end

function TicketLogic.Total(list, now, lateMultiplier)
    local total = 0
    for _, ticket in ipairs(list) do
        total = total + TicketLogic.CurrentFine(ticket, now, lateMultiplier)
    end
    return total
end

-- Returns a new list without tickets older than expireDays (0 = never expire).
function TicketLogic.Prune(list, now, expireDays)
    if not expireDays or expireDays <= 0 then return list, 0 end
    local kept, removed = {}, 0
    local maxAge = expireDays * 86400
    for _, ticket in ipairs(list) do
        if now - ticket.issued <= maxAge then
            kept[#kept + 1] = ticket
        else
            removed = removed + 1
        end
    end
    return kept, removed
end

function TicketLogic.HoursLeft(ticket, now)
    return math.max(0, math.ceil((ticket.due - now) / 3600))
end

-- Converts a framework account name to the one the framework uses.
function TicketLogic.AccountName(framework, account)
    if framework == 'esx' and account == 'cash' then return 'money' end
    return account
end
