local L = Config.Locale
local lastTicket = {}   -- [src] = os.time() of their last ticket (officer cooldown)
local lastEnter = {}    -- [src] = GetGameTimer() of their last vehicle-enter check (anti-spam)

local function debug(...)
    if Config.Debug then print('[windshield_tickets]', ...) end
end

-- Returns the vehicle entity for a net id, or nil if it is not a real vehicle.
local function getVehicle(netId)
    if type(netId) ~= 'number' then return nil end
    local entity = NetworkGetEntityFromNetworkId(netId)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return nil end
    if GetEntityType(entity) ~= 2 then return nil end
    return entity
end

local function distanceTo(src, entity)
    local a = GetEntityCoords(GetPlayerPed(src))
    local b = GetEntityCoords(entity)
    return #(a - b)
end

local function setWindshield(entity, count)
    Entity(entity).state:set('wticket', count > 0 and count or nil, true)
end

local function sendList(src)
    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return end
    local now = os.time()
    local out = {}
    for _, ticket in ipairs(Storage.GetPlayer(identifier)) do
        out[#out + 1] = {
            id = ticket.id,
            plate = ticket.plate,
            reason = ticket.reason,
            note = ticket.note,
            officerName = ticket.officerName,
            fine = TicketLogic.CurrentFine(ticket, now, Config.LateMultiplier),
            late = TicketLogic.IsLate(ticket, now),
            hoursLeft = TicketLogic.HoursLeft(ticket, now),
        }
    end
    TriggerClientEvent('windshield_tickets:list', src, out, Bridge.name == 'standalone')
end

-- Officer writes a ticket on a vehicle.
RegisterNetEvent('windshield_tickets:write', function(netId, reasonValue, note)
    local src = source
    local allowed, why = Bridge.CanWriteTickets(src)
    if not allowed then return Bridge.Notify(src, L[why], 'error') end

    local now = os.time()
    local wait = (lastTicket[src] or 0) + Config.OfficerCooldown - now
    if wait > 0 then return Bridge.Notify(src, L.cooldown:format(wait), 'error') end

    local vehicle = getVehicle(netId)
    if not vehicle or distanceTo(src, vehicle) > Config.MaxDistance then
        return Bridge.Notify(src, L.no_vehicle, 'error')
    end
    local driver = GetPedInVehicleSeat(vehicle, -1)
    if driver and driver ~= 0 and DoesEntityExist(driver) then
        return Bridge.Notify(src, L.vehicle_occupied, 'error')
    end

    local reason = TicketLogic.FindReason(Config.Reasons, reasonValue)
    local plate = TicketLogic.NormalizePlate(GetVehicleNumberPlateText(vehicle))
    if not reason or not plate then return Bridge.Notify(src, L.no_vehicle, 'error') end

    local list = Storage.GetPlate(plate)
    if #list >= Config.MaxTicketsPerPlate then return Bridge.Notify(src, L.plate_full, 'error') end

    local ticket = TicketLogic.NewTicket({
        id = Storage.NextId(),
        plate = plate,
        reason = reason,
        note = Config.AllowNote and TicketLogic.SanitizeNote(note, Config.MaxNoteLength) or nil,
        officerId = Bridge.GetIdentifier(src),
        officerName = Bridge.GetName(src),
    }, now, Config.DueHours)

    list[#list + 1] = ticket
    Storage.SetPlate(plate, list)
    setWindshield(vehicle, #list)
    lastTicket[src] = now

    Bridge.Notify(src, L.ticket_written:format(plate, ticket.fine), 'success')
    debug(('ticket #%s on %s by %s'):format(ticket.id, plate, src))
    Hooks.OnTicketWritten(src, ticket)
end)

-- A player sat in the driver seat: they take any tickets off the windshield.
RegisterNetEvent('windshield_tickets:enteredVehicle', function(netId)
    local src = source
    local nowMs = GetGameTimer()
    if lastEnter[src] and nowMs - lastEnter[src] < 2000 then return end
    lastEnter[src] = nowMs

    local vehicle = getVehicle(netId)
    if not vehicle or GetPedInVehicleSeat(vehicle, -1) ~= GetPlayerPed(src) then return end

    local plate = TicketLogic.NormalizePlate(GetVehicleNumberPlateText(vehicle))
    if not plate then return end
    local onCar = Storage.GetPlate(plate)
    if #onCar == 0 then return setWindshield(vehicle, 0) end

    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return end
    local mine = Storage.GetPlayer(identifier)
    local left, taken = {}, {}
    for _, ticket in ipairs(onCar) do
        if #mine < Config.MaxTicketsPerPlayer then
            mine[#mine + 1] = ticket
            taken[#taken + 1] = ticket
        else
            left[#left + 1] = ticket
        end
    end
    if #taken == 0 then return end

    Storage.SetPlayer(identifier, mine)
    Storage.SetPlate(plate, left)
    setWindshield(vehicle, #left)

    local now = os.time()
    local cmd = Config.Commands.list
    if #taken == 1 then
        local t = taken[1]
        Bridge.Notify(src, L.ticket_found:format(TicketLogic.CurrentFine(t, now, Config.LateMultiplier), t.reason, cmd), 'warning')
    else
        Bridge.Notify(src, L.tickets_found:format(#taken, TicketLogic.Total(taken, now, Config.LateMultiplier), cmd), 'warning')
    end
end)

RegisterNetEvent('windshield_tickets:requestList', function()
    sendList(source)
end)

RegisterNetEvent('windshield_tickets:pay', function(ticketId)
    local src = source
    ticketId = tonumber(ticketId)
    local identifier = Bridge.GetIdentifier(src)
    if not ticketId or not identifier then return end

    local mine = Storage.GetPlayer(identifier)
    local index
    for i, ticket in ipairs(mine) do
        if ticket.id == ticketId then index = i break end
    end
    if not index then return sendList(src) end

    local ticket = mine[index]
    local amount = TicketLogic.CurrentFine(ticket, os.time(), Config.LateMultiplier)

    -- Standalone servers have no money system: paying just clears the ticket.
    if Bridge.name ~= 'standalone' and not Bridge.RemoveMoney(src, amount) then
        return Bridge.Notify(src, L.not_enough:format(amount), 'error')
    end

    table.remove(mine, index)
    Storage.SetPlayer(identifier, mine)
    Bridge.Notify(src, L.paid:format(amount), 'success')

    local cut = 0
    if Bridge.name ~= 'standalone' and Config.OfficerCut > 0 and ticket.officer then
        local officerSrc = Bridge.GetSourceByIdentifier(ticket.officer)
        if officerSrc and officerSrc ~= src then
            cut = math.floor(amount * Config.OfficerCut)
            if cut > 0 then
                Bridge.AddMoney(officerSrc, cut)
                Bridge.Notify(officerSrc, L.officer_paid:format(cut), 'success')
            end
        end
    end

    Hooks.OnTicketPaid(src, ticket, amount, amount - cut)
    sendList(src)
end)

-- Officer checks the closest vehicle for tickets still on the windshield.
RegisterNetEvent('windshield_tickets:check', function(netId)
    local src = source
    local allowed, why = Bridge.CanWriteTickets(src)
    if not allowed then return Bridge.Notify(src, L[why], 'error') end

    local vehicle = getVehicle(netId)
    if not vehicle or distanceTo(src, vehicle) > Config.MaxDistance then
        return Bridge.Notify(src, L.no_vehicle, 'error')
    end
    local plate = TicketLogic.NormalizePlate(GetVehicleNumberPlateText(vehicle))
    if not plate then return Bridge.Notify(src, L.no_vehicle, 'error') end

    local list = Storage.GetPlate(plate)
    if #list == 0 then
        Bridge.Notify(src, L.check_none:format(plate), 'inform')
    else
        local total = TicketLogic.Total(list, os.time(), Config.LateMultiplier)
        Bridge.Notify(src, L.check_some:format(plate, #list, total), 'warning')
    end
end)

AddEventHandler('playerDropped', function()
    lastTicket[source] = nil
    lastEnter[source] = nil
end)

-- Server console only: checks storage and ticket math on a real server, then cleans up.
RegisterCommand('wt_selftest', function(src)
    if src ~= 0 then return end
    local pass, fail = 0, 0
    local function check(name, ok)
        if ok then pass = pass + 1 else fail = fail + 1 end
        print(('[windshield_tickets] %s %s'):format(ok and 'PASS' or 'FAIL', name))
    end
    local plate, player, now = 'WTTEST01', 'wt_selftest_player', os.time()
    Storage.SetPlate(plate, {})
    Storage.SetPlayer(player, {})
    local ticket = TicketLogic.NewTicket({ id = Storage.NextId(), plate = plate, reason = Config.Reasons[1],
        officerId = 'x', officerName = 'Test' }, now, Config.DueHours)
    Storage.SetPlate(plate, { ticket })
    local back = Storage.GetPlate(plate)
    check('kvp save/load', #back == 1 and back[1].id == ticket.id and back[1].fine == ticket.fine)
    check('json keeps fields', back[1].reason == ticket.reason and back[1].due == ticket.due)
    check('export GetPlateTickets', #exports[GetCurrentResourceName()]:GetPlateTickets(' wttest01 ') == 1)
    back[1].issued = now - (Config.ExpireDays + 1) * 86400
    Storage.SetPlate(plate, back)
    check('expired ticket pruned', Config.ExpireDays <= 0 or #Storage.GetPlate(plate) == 0)
    Storage.SetPlayer(player, { ticket })
    check('player list', #Storage.GetPlayer(player) == 1)
    Storage.SetPlayer(player, {})
    Storage.SetPlate(plate, {})
    check('cleanup', #Storage.GetPlayer(player) == 0 and GetResourceKvpString('plate:' .. plate) == nil)
    check('next id grows', Storage.NextId() > ticket.id)
    print(('[windshield_tickets] selftest: %s passed, %s failed, framework %s'):format(pass, fail, Bridge.name))
end, true)

-- Other resources can read tickets too.
exports('GetPlateTickets', function(plate)
    plate = TicketLogic.NormalizePlate(plate)
    return plate and Storage.GetPlate(plate) or {}
end)

exports('GetPlayerTickets', function(src)
    local identifier = Bridge.GetIdentifier(src)
    return identifier and Storage.GetPlayer(identifier) or {}
end)
