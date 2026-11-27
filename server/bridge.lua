-- Framework bridge (server). Everything framework-specific lives in this file.
Bridge = { name = 'standalone' }

local QB, ESX

local function started(resource)
    return GetResourceState(resource) == 'started'
end

local function detect()
    local wanted = Config.Framework
    if wanted == 'qbox' or (wanted == 'auto' and started('qbx_core')) then
        Bridge.name = 'qbox'
    elseif wanted == 'qbcore' or (wanted == 'auto' and started('qb-core')) then
        Bridge.name = 'qbcore'
        QB = exports['qb-core']:GetCoreObject()
    elseif wanted == 'esx' or (wanted == 'auto' and started('es_extended')) then
        Bridge.name = 'esx'
        ESX = exports['es_extended']:getSharedObject()
    else
        Bridge.name = 'standalone'
    end
end

local function getPlayer(src)
    if Bridge.name == 'qbox' then return exports.qbx_core:GetPlayer(src) end
    if Bridge.name == 'qbcore' then return QB.Functions.GetPlayer(src) end
    if Bridge.name == 'esx' then return ESX.GetPlayerFromId(src) end
    return nil
end

-- Returns a stable id for the character (citizenid / ESX identifier / license).
function Bridge.GetIdentifier(src)
    local player = getPlayer(src)
    if Bridge.name == 'esx' then return player and player.identifier end
    if Bridge.name == 'qbox' or Bridge.name == 'qbcore' then
        return player and player.PlayerData.citizenid
    end
    return GetPlayerIdentifierByType(src, 'license')
end

function Bridge.GetName(src)
    local player = getPlayer(src)
    if Bridge.name == 'esx' and player then return player.getName() end
    if (Bridge.name == 'qbox' or Bridge.name == 'qbcore') and player then
        local info = player.PlayerData.charinfo
        if info then return ('%s %s'):format(info.firstname, info.lastname) end
    end
    return GetPlayerName(src) or 'Officer'
end

-- Returns true, or false plus a locale key ('not_allowed' / 'not_on_duty').
function Bridge.CanWriteTickets(src)
    if Bridge.name == 'standalone' then
        if IsPlayerAceAllowed(src, Config.AcePermission) then return true end
        return false, 'not_allowed'
    end

    local player = getPlayer(src)
    if not player then return false, 'not_allowed' end

    local jobName, grade, onDuty
    if Bridge.name == 'esx' then
        local job = player.getJob()
        jobName, grade = job.name, job.grade
        onDuty = job.onDuty -- nil on older ESX versions without a duty system
    else
        local job = player.PlayerData.job
        jobName = job.name
        grade = type(job.grade) == 'table' and job.grade.level or job.grade
        onDuty = job.onduty
    end

    local minGrade = Config.Jobs[jobName]
    if not minGrade or (tonumber(grade) or 0) < minGrade then return false, 'not_allowed' end
    if Config.RequireOnDuty and onDuty == false then return false, 'not_on_duty' end
    return true
end

function Bridge.RemoveMoney(src, amount)
    local player = getPlayer(src)
    if not player then return false end
    for _, account in ipairs(Config.PayAccounts) do
        local name = TicketLogic.AccountName(Bridge.name, account)
        if Bridge.name == 'esx' then
            local acc = player.getAccount(name)
            if acc and acc.money >= amount then
                player.removeAccountMoney(name, amount, 'parking-ticket')
                return true
            end
        else
            if player.Functions.GetMoney(name) >= amount then
                return player.Functions.RemoveMoney(name, amount, 'parking-ticket') ~= false
            end
        end
    end
    return false
end

function Bridge.AddMoney(src, amount)
    local player = getPlayer(src)
    if not player or amount <= 0 then return end
    local name = TicketLogic.AccountName(Bridge.name, Config.PayAccounts[1] or 'bank')
    if Bridge.name == 'esx' then
        player.addAccountMoney(name, amount, 'parking-ticket-cut')
    else
        player.Functions.AddMoney(name, amount, 'parking-ticket-cut')
    end
end

-- Finds the online player with this identifier, or nil.
function Bridge.GetSourceByIdentifier(identifier)
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        if Bridge.GetIdentifier(src) == identifier then return src end
    end
    return nil
end

function Bridge.Notify(src, message, kind)
    TriggerClientEvent('windshield_tickets:notify', src, message, kind or 'inform')
end

detect()
print(('[windshield_tickets] framework: %s'):format(Bridge.name))
