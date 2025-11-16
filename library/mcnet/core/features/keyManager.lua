local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field
local chiffrage=require("/library/math/chiffrage")
local Internal=require("/library/mcnet/core/Internal")



_G._mcnet = _G._mcnet or {}
_G._mcnet.shared_keys = _G._mcnet.shared_keys or {}

local keyManager = {}

function keyManager.getPublicKey()
    return {_G._mcnet.shared_keys.public[1],_G._mcnet.shared_keys.public[2]}
end

function keyManager.getPrivateKey()
    return {_G._mcnet.shared_keys.private[1],_G._mcnet.shared_keys.private[2]}
end

function keyManager.initKey()
    _G._mcnet.shared_keys = chiffrage.getClesRSA()
end

function keyManager.deleteKey()
    _G._mcnet.shared_keys = {}
end

function keyManager.fetchPublicKeyOf(dest,timeout)
    expect(1, dest, "number")
    expect(2, timeout, "number", "nil")


    local Service = require("/library/mcnet/core/Service")
    local TEMP_NAME = Internal.INTERNAL_SERVICE.."_getKey"
    local name = Service.getValidName(TEMP_NAME)
    local s = Service:new(name)

    s:sendData(keyManager.getPublicKey(),dest,"getPublicKey",false)
    local msg = s:receiveData(timeout)
    s:destroy()

    if msg[1] == Internal.INTERNAL_SERVICE then
        if msg[2] == "close" then
            return "service close"
        end
        if msg[2] == "timeout" then
            return "timeout"
        end
    end

    -- msg = {serviceCible, data, destReply, serviceReply, key}
    local serviceCible, data, destReply, serviceReply, key = table.unpack(msg)
    return data
end


return keyManager
