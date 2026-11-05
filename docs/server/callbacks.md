# Callbacks

Callbacks let one side ask the other for data and wait for the answer.

## Server callback (client asks the server)

```lua
-- server
UQCore.Functions.CreateCallback('myscript:server:getMoney', function(source, cb, moneytype)
    local Player = UQCore.Functions.GetPlayer(source)
    cb(Player and Player.Functions.GetMoney(moneytype) or 0)
end)
```

```lua
-- client, with a callback function
UQCore.Functions.TriggerCallback('myscript:server:getMoney', function(amount)
    print(amount)
end, 'bank')

-- client, awaiting the result (no callback function)
local amount = UQCore.Functions.TriggerCallback('myscript:server:getMoney', 'bank')
```

## Client callback (server asks a client)

```lua
-- client: the handler receives a `cb` function as its first argument
UQCore.Functions.CreateClientCallback('myscript:client:getHeading', function(cb)
    cb(GetEntityHeading(PlayerPedId()))
end)
```

```lua
-- server
UQCore.Functions.TriggerClientCallback('myscript:client:getHeading', source, function(heading)
    print(heading)
end)

-- or awaiting
local heading = UQCore.Functions.TriggerClientCallback('myscript:client:getHeading', source)
```

{% hint style="info" %}
Without a callback function the call blocks the current thread until the answer arrives, so only use the awaiting form inside a thread or event handler.
{% endhint %}
