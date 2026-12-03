--[[
    Pain Attack 4 pull, not a visual: the server sends this only to the pulled player so their
    client (which owns its movement) gets the same linear velocity the server sim got.
]]
return function(Agent: any, Velocity: Vector3, Time: number)
    if Agent then
        Agent.__Character.__Controller:AddLinearMovement(Velocity, Time)
    end
end
