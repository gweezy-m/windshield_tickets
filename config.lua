Config = {}

-- 'auto' finds qbx_core, qb-core or es_extended by itself.
-- You can force one: 'qbox', 'qbcore', 'esx' or 'standalone'.
Config.Framework = 'auto'

-- Jobs that may write tickets. The number is the lowest job grade allowed.
Config.Jobs = {
    police = 0,
    sheriff = 0,
}

-- QBCore / Qbox / newer ESX: officers must be on duty to write tickets.
Config.RequireOnDuty = true

-- Standalone servers (no framework): players with this ACE may write tickets.
-- Example in server.cfg: add_ace group.admin windshield_tickets.issue allow
Config.AcePermission = 'windshield_tickets.issue'

-- Ticket reasons. Each one has a fixed fine. Add or remove as you like.
Config.Reasons = {
    { key = 'no_parking', label = 'Parked in a no-parking zone', fine = 150 },
    { key = 'red_curb',   label = 'Parked on a red curb',        fine = 200 },
    { key = 'hydrant',    label = 'Blocking a fire hydrant',     fine = 300 },
    { key = 'sidewalk',   label = 'Parked on the sidewalk',      fine = 250 },
    { key = 'disabled',   label = 'Disabled spot without permit', fine = 500 },
    { key = 'abandoned',  label = 'Abandoned vehicle',           fine = 400 },
}

-- Let officers type their own note on the ticket.
Config.AllowNote = true
Config.MaxNoteLength = 80

-- Officers write tickets with a command, and with ox_target / qb-target if one is running.
Config.UseTarget = true
Config.TargetDistance = 2.5

-- How close (in meters) the officer must be to the vehicle. Checked on the server.
Config.MaxDistance = 5.0

-- Seconds an officer must wait between two tickets (anti-spam).
Config.OfficerCooldown = 20

-- Most unpaid tickets one plate or one player can hold. New ones are refused after that.
Config.MaxTicketsPerPlate = 5
Config.MaxTicketsPerPlayer = 10

-- Ticket must be paid within this many real hours, or the fine is multiplied once.
Config.DueHours = 48
Config.LateMultiplier = 2.0

-- Unpaid tickets older than this many real days are deleted. 0 = keep forever.
Config.ExpireDays = 14

-- Account used to pay. 'bank' or 'cash' ('money' on ESX is handled for you).
-- If the first one has too little money, the second one is tried.
Config.PayAccounts = { 'bank', 'cash' }

-- Part of each paid fine given to the officer who wrote it (0.0 to 1.0). 0 = off.
-- The rest can go to a society account: see server/hooks.lua.
Config.OfficerCut = 0.10

-- The paper on the windshield. Offsets are from the vehicle's windscreen bone.
Config.TicketProp = {
    model = 'prop_notepad_01',
    bone = 'windscreen',
    offset = vec3(0.35, 0.10, 0.05),
    rotation = vec3(-60.0, 0.0, 0.0),
    -- If a vehicle has no windscreen bone, the paper goes here instead (from the vehicle center).
    fallbackOffset = vec3(0.35, 0.75, 0.55),
    drawDistance = 40.0,
}

-- Commands (change them if another script already uses one).
Config.Commands = {
    write = 'parkticket',   -- officer: ticket the closest vehicle
    check = 'checkplate',   -- officer: see unpaid tickets on the closest vehicle
    list  = 'tickets',      -- everyone: see and pay your own tickets
}

-- Every message the script shows. Translate here.
Config.Locale = {
    not_allowed      = 'You are not allowed to write parking tickets.',
    not_on_duty      = 'You must be on duty to write parking tickets.',
    no_vehicle       = 'No vehicle close enough.',
    vehicle_occupied = 'Someone is in the driver seat. Talk to them instead.',
    cooldown         = 'Wait %s seconds before writing another ticket.',
    plate_full       = 'This vehicle already has too many unpaid tickets.',
    ticket_written   = 'Ticket placed on %s for $%s.',
    ticket_found     = 'You took a parking ticket off the windshield: $%s for "%s". Pay it with /%s.',
    tickets_found    = 'You took %s parking tickets off the windshield ($%s total). Pay them with /%s.',
    no_tickets       = 'You have no unpaid parking tickets.',
    paid             = 'You paid a parking ticket of $%s.',
    not_enough       = 'You do not have $%s to pay this ticket.',
    officer_paid     = 'A parking ticket you wrote was paid. You got $%s.',
    check_none       = 'Plate %s has no unpaid tickets on the windshield.',
    check_some       = 'Plate %s has %s unpaid ticket(s) on the windshield, $%s total.',
    menu_title       = 'Parking tickets',
    menu_write_title = 'Write parking ticket',
    menu_reason      = 'Reason',
    menu_note        = 'Note (optional)',
    menu_pay         = 'Pay $%s',
    late             = 'LATE',
    due_in           = 'Due in %s h',
    target_label     = 'Write parking ticket',
    menu_dismiss     = 'Dismiss',
    confirm_pay      = 'Pay **$%s** for "%s"?',
    confirm_dismiss  = 'Dismiss this ticket?',
    writing          = 'Writing ticket...',
}

-- Show debug prints in the server and client console.
Config.Debug = false
