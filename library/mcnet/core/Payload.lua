local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field
local Service=require("/library/mcnet/core/Service")

local Payload = {}

Payload.__index = Payload

function Payload:new(serviceCible,serviceReply,data,Pkey)
    if type(serviceCible)~="string" then
        error("bad argument #1 (string expected)",2)
    end
    if getmetatable(serviceReply) ~= Service then
        error("bad argument #2 (Service expected)",2)
    end
    data = data or ""
    if not Service.exist(serviceReply) then
        error("Service '"..serviceReply.name.."' does not exist",2)
    end
    if type(Pkey) ~= "table" or
       type(Pkey[1]) ~= "number" or
       type(Pkey[2]) ~= "number" then
        Pkey = false
    else
        Pkey = {Pkey[1],Pkey[2]}
    end
    
    local instance = {}
    setmetatable(instance, Payload)
    instance.serviceCible = serviceCible
    instance.serviceReply = serviceReply.name
    instance.data = data
    instance.Pkey = Pkey

    return instance
end

function Payload.asPayload(tbl)
    if type(tbl) == "table" and
       type(tbl.serviceCible) == "string" and
       type(tbl.serviceReply) == "string" and
       tbl.data ~= nil and
       ((type(tbl.Pkey) == "table" and type(tbl.Pkey[1]) == "number" and type(tbl.Pkey[2]) == "number") 
        or tbl.Pkey == false) then
        setmetatable(tbl, Payload)
        return tbl
    end
    return nil
end

return Payload