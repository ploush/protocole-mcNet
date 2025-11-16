local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field

local chiffrage=require("/library/math/chiffrage")
local Payload=require("/library/mcnet/core/Payload")
local Interface=require("/library/mcnet/core/Interface")
local keyManager=require("/library/mcnet/core/features/keyManager")
local resolverDNS=require("/library/mcnet/core/features/resolverDNS")

local pretty = require("cc.pretty")

local config = {
    defaultTimeout = 10
}

local Packet = {}
Packet.__index = Packet
Packet.Payload = Payload
-- static methods
function Packet.receive()
    local pk = nil
    while pk==nil do
        pk = Interface.receive()
        pk = Packet.asPacket(pk)
        if pk ~= nil and pk.dest ~= os.getComputerID() then
            pk = nil
        end
        if pk ~= nil then
            local privateKey = keyManager.getPrivateKey()
            if pk.secure and privateKey~=nil then
                pk:dechiffrage(privateKey)
            end
            pk.payload = Payload.asPayload(pk.payload)
            if pk.payload == nil then
                pk = nil
            end
        end
    end
    return {"network",pk}
end

function Packet.asPacket(tbl)
    if type(tbl) == "table" and
       (type(tbl.dest) == "number" or type(tbl.dest) == "string") and
       type(tbl.destReply) == "number" and
       (type(tbl.secure) == "boolean") and
       tbl.payload ~= nil then
        setmetatable(tbl, Packet)
        return tbl
    end
    
    return nil
end

-- instance methods
function Packet:new(dest,secure,payload) -- dest, secure or key for encryption, payload
    expect(1, dest, "number", "string")
    expect(2, secure, "boolean","table")
    secure=secure or false
    if not getmetatable(payload) == Payload then
        error("bad argument #3 (Payload expected)",2)
    end
    
    local res = nil

    local instance = {}
    setmetatable(instance, Packet)

    instance.dest = dest
    instance.destReply = os.getComputerID()
    instance.secure = secure and true
    instance.payload = payload

    res = instance:resolveDest()
    if res ~= nil then
        return nil,res
    end

    if instance.secure then
        res = instance:chiffrage(secure)
        if res ~= nil then
            return nil,res
        end
    end

    return instance
end

function Packet:send()
    if self.dest == os.getComputerID() then
        Interface.sendToOneself(self)
        return
    end
    Interface.update()
    Interface.send(self)
end



function Packet:chiffrage(key) -- returns error
    expect(1, key, "table", "boolean")
    local k = key

    if type(key) == "boolean" then
        k = keyManager.fetchPublicKeyOf(self.dest,config.defaultTimeout)
        if k == "service close" then
            return "service close during encryption"
        end
        if k == "timeout" then
            return "timeout during encryption"
        end
    end

    if type(k) ~= "table" or
       type(k[1]) ~= "number" or
       type(k[2]) ~= "number" then
        print("no key to encrypt")
        return "no key for encryption"
    end

    self.payload = chiffrage.chiffrage(k,self.payload)

    return nil
end

function Packet:dechiffrage(key) -- returns error
    if type(key) ~= "table" or
       type(key[1]) ~= "number" or
       type(key[2]) ~= "number" then
        print("no key to decrypt")
        return "no key"
    end
    self.payload = chiffrage.dechiffrage(key,self.payload)
    return nil
end

function Packet:resolveDest()  -- returns error
    local dest = resolverDNS.resolve(self.dest,self.secure)
    if dest ~= nil then
        self.dest = dest
        return nil
    end
    return "recipient unknown or unreachable, check your network or dns configuration"
end

return Packet