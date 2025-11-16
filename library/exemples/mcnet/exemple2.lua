-- exemple of server :

local Mcnet=require("/library/mcnet/Mcnet")

Mcnet.open()

-- creation service
local NAME_SERVICE = "serverService"
local name = Mcnet.Service.getValidName(NAME_SERVICE)
local s = Mcnet.Service:new(name)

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

Mcnet.close() -- is optional