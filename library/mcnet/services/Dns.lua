local Service = require("/library/mcnet/core/Service")
local Internal = require("/library/mcnet/core/Internal")
local configLoader = require("/library/mcnet/core/configLoader")

local DATA_PATH = "/library/config/mcnet/services/dns.conf"

local Dns = {}

function Dns.run()
    local NAME_SERVICE = "dns"
    print(NAME_SERVICE.." service loading")
    
    if not fs.exists(DATA_PATH) then
        --creation du fichier de config DNS par defaut
        local fileDNS = fs.open(DATA_PATH,"w")
        fileDNS.writeLine("# format ")
        fileDNS.writeLine("# name:id")
        fileDNS.close()
    end
    --chargement des entrees DNS
    local dnsTable = configLoader.load(DATA_PATH,"number",":")
    local s = Service:new(NAME_SERVICE)
    if s==nil then
        print(NAME_SERVICE.." service already exists")
        return
    end
    if dnsTable == nil then
        print(NAME_SERVICE.." is broken")
        return
    end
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
        if serviceCible == NAME_SERVICE and serviceReply~="error" then
            local responseData="not found"
            if type(data) == "string" then -- fonctionnement dns
                local id = dnsTable[data]
                if id~=nil then
                    responseData=id
                end
            elseif type(data)=="number" then -- fonctionnement reverse dns
                for name,id in pairs(dnsTable) do
                    if id==data then
                        responseData=name
                        break
                    end
                end
            end
            s:sendData(responseData,destReply,serviceReply,key)
        end
    end
    s:destroy()
end

return Dns
