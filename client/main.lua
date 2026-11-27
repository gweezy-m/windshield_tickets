local L = Config.Locale
local props = {}   -- [vehicle] = prop entity on its windshield

RegisterNetEvent('windshield_tickets:notify', function(message, kind)
    ClientBridge.Notify(message, kind)
end)

local function closestVehicle()
    local vehicle = lib.getClosestVehicle(GetEntityCoords(cache.ped), Config.TargetDistance + 1.0, false)
    if vehicle and NetworkGetEntityIsNetworked(vehicle) then return vehicle end
    return nil
end

-- Officer flow: pick reason, short clipboard animation, send to server.
local function writeTicket(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) then return ClientBridge.Notify(L.no_vehicle, 'error') end
    local reason, note = ClientBridge.AskTicket()
    if not reason then return end

    local done = lib.progressCircle({
        duration = 3500,
        label = L.writing,
        position = 'bottom',
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { scenario = 'WORLD_HUMAN_CLIPBOARD' },
    })
    ClearPedTasks(cache.ped)
    if not done or not DoesEntityExist(vehicle) then return end
    TriggerServerEvent('windshield_tickets:write', NetworkGetNetworkIdFromEntity(vehicle), reason, note)
end

RegisterCommand(Config.Commands.write, function()
    CreateThread(function() writeTicket(closestVehicle()) end)
end, false)

RegisterCommand(Config.Commands.check, function()
    local vehicle = closestVehicle()
    if not vehicle then return ClientBridge.Notify(L.no_vehicle, 'error') end
    TriggerServerEvent('windshield_tickets:check', NetworkGetNetworkIdFromEntity(vehicle))
end, false)

RegisterCommand(Config.Commands.list, function()
    TriggerServerEvent('windshield_tickets:requestList')
end, false)

RegisterNetEvent('windshield_tickets:list', function(list, standalone)
    ClientBridge.ShowTickets(list, standalone, function(id)
        CreateThread(function()
            local ticket
            for _, t in ipairs(list) do if t.id == id then ticket = t end end
            if not ticket then return end
            local answer = lib.alertDialog({
                header = L.menu_title,
                content = standalone and L.confirm_dismiss or L.confirm_pay:format(ticket.fine, ticket.reason),
                centered = true,
                cancel = true,
            })
            if answer == 'confirm' then TriggerServerEvent('windshield_tickets:pay', id) end
        end)
    end)
end)

ClientBridge.AddTarget(function(vehicle)
    CreateThread(function() writeTicket(vehicle) end)
end)

-- Sitting in the driver seat takes the tickets off the windshield.
lib.onCache('seat', function(seat)
    if seat ~= -1 then return end
    SetTimeout(250, function()
        local vehicle = GetVehiclePedIsIn(cache.ped, false)
        if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= cache.ped then return end
        if not NetworkGetEntityIsNetworked(vehicle) then return end
        TriggerServerEvent('windshield_tickets:enteredVehicle', NetworkGetNetworkIdFromEntity(vehicle))
    end)
end)

-- Windshield paper: a local prop on every nearby vehicle whose state says it has tickets.
local function addProp(vehicle)
    local p = Config.TicketProp
    local model = joaat(p.model)
    if not lib.requestModel(model, 5000) then return end
    if not DoesEntityExist(vehicle) then return SetModelAsNoLongerNeeded(model) end

    local coords = GetEntityCoords(vehicle)
    local prop = CreateObject(model, coords.x, coords.y, coords.z, false, false, false)
    SetModelAsNoLongerNeeded(model)
    SetEntityCollision(prop, false, false)

    local bone = GetEntityBoneIndexByName(vehicle, p.bone)
    local offset = p.offset
    if bone == -1 then bone, offset = 0, p.fallbackOffset end
    AttachEntityToEntity(prop, vehicle, bone, offset.x, offset.y, offset.z,
        p.rotation.x, p.rotation.y, p.rotation.z, false, false, false, false, 2, true)
    props[vehicle] = prop
end

local function removeProp(vehicle)
    local prop = props[vehicle]
    if prop and DoesEntityExist(prop) then DeleteEntity(prop) end
    props[vehicle] = nil
end

CreateThread(function()
    local maxDist = Config.TicketProp.drawDistance
    while true do
        local here = GetEntityCoords(cache.ped)
        local wanted = {}
        for _, vehicle in ipairs(GetGamePool('CVehicle')) do
            if #(GetEntityCoords(vehicle) - here) < maxDist then
                local state = Entity(vehicle).state
                if state and state.wticket then wanted[vehicle] = true end
            end
        end
        for vehicle in pairs(props) do
            if not wanted[vehicle] or not DoesEntityExist(vehicle) then removeProp(vehicle) end
        end
        for vehicle in pairs(wanted) do
            if not props[vehicle] then addProp(vehicle) end
        end
        Wait(1000)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for vehicle in pairs(props) do removeProp(vehicle) end
    ClientBridge.RemoveTarget()
end)
