-- exemple of server started automatically by mcnet (file /library/mcnet/services/ServerService.lua):

local Mcnet=require("/library/mcnet/Mcnet")

local ServerService = {}

function ServerService.run() -- format for mcnet
    local NAME_SERVICE = "serverService"
    local name = Mcnet.Service.getValidName(NAME_SERVICE)
    print(name.." service loading") --this print is important for maintainers

    local s = Mcnet.Service:new(NAME_SERVICE)
    --potiential pre process
    
    --end of pre process
    print(name.." service started") --this print is important for maintainers
    while true do
        local received = s:receiveData() -- wait indefinitely a message
        if (received[1]==Mcnet.getInternalServiceName()) then -- end of service
            if received[2]=="close" then
                break
            end
        end

        -- msg = {myService, data, recipientSender, serviceSender, publicKey}
        local myService, data, recipientSender, serviceSender, publicKey = table.unpack(received)
        -- process global

        if myService == name and serviceSender~="error" then
        -- process for message
            print("process message : ", data)

        -- a potential answer
            s:sendData("the answer",recipientSender,serviceSender,publicKey)
        end
    end
    s:destroy()
end

return ServerService