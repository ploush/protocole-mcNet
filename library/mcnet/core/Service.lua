local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field
local utilsTable=require("/library/utils/table")
local internal=require("/library/mcnet/core/Internal")
local keyManager=require("/library/mcnet/core/features/keyManager")


local pretty = require("cc.pretty")


_G._mcnet = _G._mcnet or {}
_G._mcnet.shared_service_list = _G._mcnet.shared_service_list or {}

local forbidden_service_names={
    "modem_message",
    internal.INTERNAL_SERVICE
}


local Service = {}
Service.__index = Service

-- static methods
function Service.getValidName(nom)
    expect(1, nom, "string")
    local original_name=nom
    if Service.exist(original_name) or utilsTable.contains(forbidden_service_names,original_name) then
        local i=1
        repeat
            i=i+1
            nom=original_name.."_"..tostring(i)
        until not(Service.exist(nom)) and not(utilsTable.contains(forbidden_service_names,nom))
    end
    return nom
end

function Service.exist(service)
    if getmetatable(service)~=Service and type(service)~="string" then
        error("bad argument #1 (string or Service expected)",2)
    end
    local nom = service
    if getmetatable(service)==Service then
        nom = service.name
    end
    for _, s in ipairs(_G._mcnet.shared_service_list) do
        if s.name == nom then
            return true
        end
    end
    return false
end

function Service.getErrorService()
    _G._mcnet.error_service = _G._mcnet.error_service or Service:new("error")
    return _G._mcnet.error_service
end

-- instance
function Service:new(nom)
    expect(1, nom, "string")
    if utilsTable.contains(forbidden_service_names,nom) then
        error("Service name '"..nom.."' is forbidden",2)
    end
    if Service.exist(nom) then
        error("Service '"..nom.."' already exists",2)
    end

    local instance = {}
    setmetatable(instance, Service)
    instance.name = nom
    table.insert(_G._mcnet.shared_service_list,instance)

    return instance
end

function Service:sendData(data,dest,serviceCible,secure) -- data, dest, service, secure or key for encryption or nil
    expect(2, dest, "number", "string")
    expect(3, serviceCible, "string")
    expect(4, secure, "boolean","table", "nil")
    
    local Packet=require("/library/mcnet/core/Packet")
    
    local key = secure or false

    if secure then
        key = keyManager.getPublicKey()
    end
    local pl = Packet.Payload:new(serviceCible,self,data,key)
    local pk,error = Packet:new(dest,secure,pl)
    if pk == nil then
        return error
    end
    pk:send()
    return nil
end

function Service:receiveData(timeout) -- si internal_service returns {internal_service, msg } sinon returns {serviceCible, data, destReply, serviceReply [, key]}
    expect(1, timeout, "number", "nil")

    local res
    if timeout==nil then
        parallel.waitForAny(
            function()
                res = {os.pullEvent(self.name)}
            end,
            function()
                res = internal.receive("close")
            end
        )
    else
        parallel.waitForAny(
            function()
                res = {os.pullEvent(self.name)}  -- serviceCible, packet
            end,
            function()
            res = internal.receive("close") --internal_service, msg
            end,
            function()
                os.sleep(timeout)
                res = {internal.INTERNAL_SERVICE,"timeout"}
            end
        )
    end
    if res[1]==internal.INTERNAL_SERVICE then -- si message interne
        return res
    end
    return {res[1],res[2].payload.data,res[2].destReply,res[2].payload.serviceReply,res[2].payload.Pkey} -- sinon
end

function Service:destroy()
    for i, service in ipairs(_G._mcnet.shared_service_list) do
        if service == self then
            table.remove(_G._mcnet.shared_service_list,i)
            break
        end
    end
    self = nil
end

return Service