local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field
local Internal = require("/library/mcnet/core/Internal")
local configLoader = require("/library/mcnet/core/configLoader")

local MAX_URL = 16


_G._mcnet = _G._mcnet or {}
_G._mcnet.dnsCache= _G._mcnet.dnsCache or {}

local resolverDNS = {}
local confNetwork = configLoader.load("/library/config/mcnet/system/network.conf","number") or {defaultTimeout=10}
local confDNS = configLoader.load("/library/config/mcnet/system/resolverdns.conf","number") or {}

resolverDNS.__index = resolverDNS

local function localGet(name)
    expect(1, name, "string")
    if _G._mcnet.dnsCache[name] then
        local diff_time = os.epoch("utc") - _G._mcnet.dnsCache[name].time
        if (diff_time)<300000 then -- 5 minutes (tps en ms)
            return _G._mcnet.dnsCache[name].ip
        end
    end
    return nil
end

local function localSet(name, ip)
    expect(1, name, "string")
    expect(2, ip, "number")
    _G._mcnet.dnsCache[name]  = _G._mcnet.dnsCache[name] or {}
    _G._mcnet.dnsCache[name].ip = ip
    _G._mcnet.dnsCache[name].time = os.epoch("utc")

    while #(_G._mcnet.dnsCache) >= MAX_URL do
        local old
        local old_value
        for k,v in pairs(_G._mcnet.dnsCache) do
            if not old or v.time < old_value.time then
                old = k
                old_value = v
            end
        end
        _G._mcnet.dnsCache[old] = nil
    end
end

function resolverDNS.resolve(url, secure, forceRequest)
    expect(1, url, "string", "number")
    expect(3, forceRequest, "boolean", "nil")
    forceRequest = forceRequest or false

    if type(url) == "number" then
        return url
    end

    local ip = localGet(url) --get in cache

    if ip and not forceRequest then
        return ip
    end

    local Service = require("/library/mcnet/core/Service")
    local TEMP_NAME = Internal.INTERNAL_SERVICE.."_resolveDNS"
    local name = Service.getValidName(TEMP_NAME)
    local s = Service:new(name)

    for k,v in pairs(confDNS) do
        s:sendData(url,v,"dns",secure)
        local msg = s:receiveData(confNetwork.defaultTimeout)

        if (msg[1]==Internal.INTERNAL_SERVICE) then
            if msg[2]=="close" then
                break
            end
        end
        
        if msg[1] == name then
            -- msg = {serviceCible, data, destReply, serviceReply, key}
            local serviceCible, data, destReply, serviceReply, key = table.unpack(msg)
            if serviceCible == name and serviceReply~="error" then
                if type(data) == "number" then
                    localSet(url,data)
                    s:destroy()
                    return data
                end
            end
        end
    end
    s:destroy()
    return nil
end

return resolverDNS