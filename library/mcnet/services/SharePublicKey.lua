local Service = require("/library/mcnet/core/Service")
local keyManager = require("/library/mcnet/core/features/keyManager")
local Internal = require("/library/mcnet/core/Internal")

local SharePublicKey = {}
SharePublicKey.__index = SharePublicKey

function SharePublicKey.run()
    local NAME_SERVICE = "getPublicKey"
    print(NAME_SERVICE.." service loading")
    local s = Service:new(NAME_SERVICE)
    print(NAME_SERVICE.." service started")
    while true do
        local msg = s:receiveData()
        if (msg[1]==Internal.INTERNAL_SERVICE) then
            if msg[2]=="close" then
                break
            end
        end

        -- msg = {serviceCible, data, destReply, serviceReply, key}
        local serviceCible, data, destReply, serviceReply, key = table.unpack(msg)
        if type(data) == "table" and
           type(data[1]) == "number" and
           type(data[2]) == "number" then
            key = data
        end
        if serviceCible == NAME_SERVICE and serviceReply~="error" then
            s:sendData(keyManager.getPublicKey(),destReply,serviceReply,key)
        end
    end
    s:destroy()
end

return SharePublicKey
