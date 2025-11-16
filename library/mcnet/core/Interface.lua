local args = {...}

local CHANNEL_TRANSMISSION = 42

local modems = {}

local Interface = {}

Interface.__index = Interface

function Interface.open()
    for _, modem in ipairs(modems) do
        if not(modem.isOpen(CHANNEL_TRANSMISSION)) then
            modem.open(CHANNEL_TRANSMISSION)
        end
    end
end

function Interface.close()
    for _, modem in ipairs(modems) do
        if modem.isOpen(CHANNEL_TRANSMISSION) then
            modem.close(CHANNEL_TRANSMISSION)
        end
    end
end

function Interface.update()
    modems={peripheral.find("modem")}
    Interface.open()
end

function Interface.sendToOneself(data)
    os.queueEvent("modem_message",nil,CHANNEL_TRANSMISSION,CHANNEL_TRANSMISSION,data,0)
end

function Interface.send(data)
    for _,modem in ipairs(modems) do
        modem.transmit(CHANNEL_TRANSMISSION,CHANNEL_TRANSMISSION,data)
    end
end

function Interface.receive()
    local eventData
    repeat
        eventData = {os.pullEvent("modem_message")}
    until eventData[3]==CHANNEL_TRANSMISSION
    return eventData[5]
end

if #modems==0 then
    Interface.update()
end

if args[1]=="send" then
    os.sleep(0.1)
    Interface.send(args[2])
end

return Interface