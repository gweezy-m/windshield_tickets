-- Edit this file to connect the script to your own systems.
-- It is not encrypted, and updates will tell you if it changes.
Hooks = {}

-- Runs after a ticket is placed on a windshield.
-- Use it for Discord logs, MDT records, dispatch, etc.
function Hooks.OnTicketWritten(officerSrc, ticket)
    -- Example: print(('[tickets] %s ticketed %s for $%s'):format(ticket.officerName, ticket.plate, ticket.fine))
end

-- Runs after a player pays a ticket.
-- `societyAmount` is the fine minus the officer cut. Send it to your society account here.
function Hooks.OnTicketPaid(payerSrc, ticket, amountPaid, societyAmount)
    -- QBCore (qb-banking):   exports['qb-banking']:AddMoney('police', societyAmount, 'parking-ticket')
    -- Qbox (Renewed-Banking): exports['Renewed-Banking']:addAccountMoney('police', societyAmount)
    -- ESX (esx_addonaccount):
    -- TriggerEvent('esx_addonaccount:getSharedAccount', 'society_police', function(account)
    --     if account then account.addMoney(societyAmount) end
    -- end)
end
