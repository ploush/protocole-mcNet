local Internal = {}
Internal.__index = Internal

Internal.INTERNAL_SERVICE="mcnet"

local function send(message)
    os.queueEvent(Internal.INTERNAL_SERVICE,message)
end

function Internal.sendClose()
    send("close")
end

function Internal.receive(filter) -- returns {service,data}
    if filter == nil then
        return {os.pullEvent(Internal.NTERNAL_SERVICE)}
    end
    local res
    repeat
        res = {os.pullEvent(Internal.INTERNAL_SERVICE)}
    until res[2]==filter
    return res
end

return Internal