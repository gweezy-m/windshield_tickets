# Windshield Tickets

![Windshield Tickets](docs/preview.png)

> New release: checked with offline logic tests, not yet tested on a live server. Bug reports are welcome in Issues.

Parking tickets that officers leave **on the windshield**. The owner walks back to the car, sees the paper, gets in, and finds the fine. Pay it with `/tickets` before it is late, or it doubles.

- ESX, QBCore, Qbox (auto-detected) and Standalone
- No database: tickets are saved with FiveM's built-in KVP storage
- ox_target and qb-target support, plus commands
- Light on the client: one cheap check per second, only near ticketed cars
- Every check runs on the server (job, duty, distance, cooldown, limits)
- Fully open source, one config file, every message translatable

## Requirements
- [ox_lib](https://github.com/overextended/ox_lib)
- Optional: ox_target or qb-target

## Install
1. Put the `windshield_tickets` folder in your `resources` folder.
2. Add this to `server.cfg`, **after** your framework and ox_lib:
   ```
   ensure windshield_tickets
   ```
3. Open `config.lua` and set your police jobs, fines and commands.
4. Standalone only: give officers the permission, for example
   `add_ace group.admin windshield_tickets.issue allow`

## How it works
1. **Officer:** stand next to a parked, empty car. Use the target option or `/parkticket`, pick a reason, add a note. A short clipboard animation plays and a paper appears on the windshield for everyone nearby.
2. **Owner:** sits in the driver seat, takes the ticket off the windshield and gets a notification with the fine.
3. **Pay:** `/tickets` shows every unpaid ticket with the plate, officer, note and time left. Click one to pay (bank first, then cash). Late tickets are multiplied by `Config.LateMultiplier`.
4. **Check:** officers can use `/checkplate` next to a car to see tickets still on its windshield.

## Config highlights
| Setting | Default | What it does |
|---|---|---|
| `Config.Jobs` | police, sheriff (grade 0) | Who can write tickets |
| `Config.Reasons` | 6 reasons, $150-$500 | Reasons and their fines |
| `Config.DueHours` / `LateMultiplier` | 48 h / x2 | When a ticket becomes late, and the penalty |
| `Config.ExpireDays` | 14 | Old unpaid tickets are deleted |
| `Config.OfficerCut` | 10% | Paid to the officer who wrote it (if online) |
| `Config.TicketProp` | notepad on windscreen bone | Prop model and position |

## Hooks (server/hooks.lua)
`Hooks.OnTicketWritten(officerSrc, ticket)` and `Hooks.OnTicketPaid(payerSrc, ticket, amountPaid, societyAmount)`. Send money to your society account, log to Discord, or add an MDT record. Examples for qb-banking, Renewed-Banking and esx_addonaccount are inside.

## Exports (server)
```lua
exports.windshield_tickets:GetPlateTickets('ABC123')  -- tickets still on that windshield
exports.windshield_tickets:GetPlayerTickets(source)   -- tickets a player has taken and not paid
```

## Notes
- Tickets belong to the plate until someone takes them off the windshield by driving the car. Then they belong to that player.
- If a ticketed car is stored in a garage, the paper is no longer drawn, but the ticket is kept and is picked up the next time someone drives that plate.
- Standalone servers have no money: "paying" just clears the ticket.

## License
MIT. See LICENSE.
