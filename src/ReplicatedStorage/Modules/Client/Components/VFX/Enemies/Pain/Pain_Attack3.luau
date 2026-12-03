--[[
    Pain Attack 3: placeholder Black Receiver rods. Plain cylinders stuck tilted into the ground
    where the server planted them, then fly along their facing when launched.
]]
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Effects = require(Shared.Utility.Effects)

const ROD_SIZE = Vector3.new(4.2, 0.35, 0.35)
const TILT = CFrame.Angles(math.rad(-35), 0, 0) -- tip dips into the ground
const TO_CYLINDER = CFrame.Angles(0, math.pi / 2, 0) -- cylinders run along X

return function(Planted: {CFrame}, Height: number, LaunchDelay: number, Speed: number, Time: number)
    for _, From in Planted do
        -- stuck pose: centered a bit back along the rod so only the tip is buried
        local Stuck = (From - Vector3.yAxis * Height) * TILT
        Stuck -= Stuck.LookVector * ROD_SIZE.X * 0.25

        local Rod = Instance.new('Part')
        Rod.Shape = Enum.PartType.Cylinder
        Rod.Size = ROD_SIZE
        Rod.Color = Color3.fromRGB(105, 105, 110)
        Rod.Material = Enum.Material.Metal
        Rod.Anchored = true
        Rod.CanCollide = false
        Rod.CanQuery = false
        Rod.CFrame = Stuck * TO_CYLINDER
        Rod.Parent = Effects:GetParent(script.Name)

        task.delay(LaunchDelay, function()
            Rod.CFrame = From * TO_CYLINDER
            Effects:Tween(Rod, {Time}, {CFrame = Rod.CFrame + From.LookVector * Speed * Time})
        end)
        Effects:CleanUp(Rod, LaunchDelay + Time)
    end
end
