-- Saves tickets with FiveM's built-in key-value store (KVP). No database needed.
-- "plate:<PLATE>"   = tickets still on a windshield (nobody took them yet)
-- "player:<ID>"     = tickets a player took off a windshield (theirs to pay)
Storage = {}

local function read(key)
    local raw = GetResourceKvpString(key)
    if not raw or raw == '' then return {} end
    local ok, data = pcall(json.decode, raw)
    if ok and type(data) == 'table' then return data end
    return {}
end

local function write(key, list)
    if #list == 0 then
        DeleteResourceKvp(key)
    else
        SetResourceKvp(key, json.encode(list))
    end
end

local function load(key)
    local list, removed = TicketLogic.Prune(read(key), os.time(), Config.ExpireDays)
    if removed > 0 then write(key, list) end
    return list
end

function Storage.NextId()
    local id = GetResourceKvpInt('next_id') + 1
    SetResourceKvpInt('next_id', id)
    return id
end

function Storage.GetPlate(plate) return load('plate:' .. plate) end
function Storage.SetPlate(plate, list) write('plate:' .. plate, list) end
function Storage.GetPlayer(identifier) return load('player:' .. identifier) end
function Storage.SetPlayer(identifier, list) write('player:' .. identifier, list) end
