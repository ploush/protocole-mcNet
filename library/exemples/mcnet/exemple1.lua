-- exemple of client :

local Mcnet=require("/library/mcnet/Mcnet")

Mcnet.open()

local name = Mcnet.Service.getValidName("client")
local s = Mcnet.Service:new(name)
local error = s:sendData("hello","theServer","theServiceTarget",false)
if error then
    s:destroy()
    print("error : ",error)
    return
end

local received = s:receiveData(10)
s:destroy() -- important !!!

-- msg = {myService, data, recipientSender, serviceSender, publicKey}
local myService, data, recipientSender, serviceSender, publicKey = table.unpack(received)
if myService == Mcnet.getInternalServiceName() then
    print("internal message : ", data)
elseif myService == name and serviceSender~="error" then
    print(data)
elseif recipientSender=="error" then
    print(data)
end

Mcnet.close() -- is optional
return