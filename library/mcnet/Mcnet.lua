local args = {...}

local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field
local Interface = require("/library/mcnet/core/Interface")
local Internal = require("/library/mcnet/core/Internal")
local Service = require("/library/mcnet/core/Service")
local Packet = require("/library/mcnet/core/Packet")
local keyManager = require("/library/mcnet/core/features/keyManager")
local configLoader = require("/library/mcnet/core/configLoader")
local resolverDNS = require("/library/mcnet/core/features/resolverDNS")


local ALLOWED_SERVICE_PATH = "library/config/mcnet/system/allow-service.conf"
local SERVICE_PATH = "library/mcnet/services"

Mcnet = {}
Mcnet.__index = Mcnet
Mcnet.Service = Service
Mcnet.ConfigLoader = configLoader


local function resetListService()
    _G._mcnet = _G._mcnet or {}
    _G._mcnet.shared_service_list = {}

    if _G._mcnet.error_service ~= nil then
        _G._mcnet.error_service:destroy()
    end
    _G._mcnet.error_service = Service:new("error")
end

local function forceInteractFlag()
  -- Vérifie si la bibliothèque 'debug' est disponible (elle peut être désactivée)
  if not debug then
    print("Bibliothèque 'debug' non disponible. Impossible de forcer la fermeture.")
    return
  end
  local processes = select(2, debug.getupvalue(multishell.getCount, 1))
  
  if not processes then
    print("Impossible de trouver la table des processus multishell.")
    return
  end
  
  -- Récupère l'ID du shell ACTUEL
  local currentID = multishell.getCurrent()
  
  -- Trouve notre processus dans la table et modifie le flag
  if processes[currentID] then
    processes[currentID].bInteracted = true
  else
    print("Impossible de trouver le processus actuel ("..tostring(currentID)..")")
  end
end

function Mcnet.help()
    print("Mcnet.help() -> nil ; print this help")
    print("Mcnet.open() -> nil ; open mcnet")
    print("Mcnet.close() -> nil ; close mcnet")
    print("Mcnet.Service.exist(Service/Name) -> boolean ; check if service exist")
    print("Mcnet.Service.getValidName(name) -> string ; get a valid name for service, this name is not reserved")
    print("Mcnet.Service.getErrorService() -> Service ; get the error service")
    print("Mcnet.Service:new(name) -> (Service) s ; create service")
    print("s:sendData(data,dest,serviceCible[,secure]) -> error ; send data to dest, secure can be a boolean or a rsaKey")
    print("s:receiveData([timeout]) -> {serviceCible, data [, destReply, serviceReply, key]} ; receive data from dest, timeout is in seconds, if internal message serviceCible=\""..Internal.INTERNAL_SERVICE.."\" and data=internal_message")
    print("s:destroy() -> nil ; destroy service, if is not realise, memory leak will occur")
    print("Mcnet.ConfigLoader.load(path [, typeData] [,sep]) -> table ; load config file")
    print("Mcnet.ConfigLoader.load(path, \"library\", sep, directory) -> table ; load library in directory from config file")
    print("Mcnet.getInternalServiceName() -> string ; get internal service name")
    print("exemples of usage a presente in /library/exemples/mcnet/")
end

function Mcnet.getInternalServiceName()
    return Internal.INTERNAL_SERVICE
end

function Mcnet.open()
    Interface.update()
    -- verifie si mcnet est deja ouvert
    local nbshell=multishell.getCount()
    for i = 1, nbshell, 1 do
        if multishell.getTitle(i)==Internal.INTERNAL_SERVICE then
            return
        end        
    end
    -- sinon remise a zero et creation
    resetListService()
    keyManager.deleteKey()
    local shell_id = multishell.launch(_ENV,"/library/mcnet/Mcnet.lua","start")
    multishell.setTitle(shell_id,Internal.INTERNAL_SERVICE)
end

function Mcnet.close()
    Interface.close()
    Internal.sendClose()
end

local function receive()
    print("mcnet started")
    local msgRecu
    while true do
        parallel.waitForAny(
            function()
                msgRecu=Packet.receive() -- msgRecu={"network",pk}
            end,
            function()
                msgRecu=Internal.receive("close") -- msgRecu={"internal_service",msg}
            end
        )
        if (msgRecu[1]==Internal.INTERNAL_SERVICE) then
            if msgRecu[2]=="close" then
                break
            end
        end

        if getmetatable(msgRecu[2]) == Packet then
            local pk = msgRecu[2]
            local pl = pk.payload
            if getmetatable(pl)==Packet.Payload then

                if Service.exist(pl.serviceCible) then
                    os.queueEvent(pl.serviceCible,pk)
                
                else --msg Error
                    if pl.serviceCible~="error" then
                        Service.getErrorService():sendData("no service named "..pl.serviceCible, pk.destReply, pl.serviceReply, pl.Pkey)
                    end
                end
            end
        end
        
    end
end

-- services a utiliser ---------------------------------------------------
local function getAllowedService()
    local allowedService = {receive}
    if not fs.exists(ALLOWED_SERVICE_PATH) then
        -- creation du fichier de config par defaut
        local file = fs.open(ALLOWED_SERVICE_PATH,"w")
        file.writeLine("getPublicKey=true")
        file.writeLine("dns=false")
        file.close()
    end
    local services = configLoader.load(ALLOWED_SERVICE_PATH,"library","=",SERVICE_PATH)
    services = services or {}
    for k,v in pairs(services) do
        if (v.run~=nil) then
            table.insert(allowedService,v.run)
        end
    end
    return table.unpack(allowedService)
end

-- execution -------------------------------------------------------------
if args[1]=="start" then
    keyManager.initKey()
    forceInteractFlag()
    parallel.waitForAll(getAllowedService())
    print("mcnet closed")
    local i = multishell.getCurrent()
    multishell.setTitle(i,"closed")
    shell.exit()
    return
end

return Mcnet