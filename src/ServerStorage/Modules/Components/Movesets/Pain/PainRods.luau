--[[
    Pain's passive: every Anti-Matter hit impales a Black Receiver rod (1 stack of Energy Disruption).
    At 10 rods, the next hit stuns and drains 90-100% energy + 25% ult, then clears the rods.
    Rods cleanse 1 per 0.4s while the target stands still.
]]
local Rng = Random.new()

const TAG = 'Energy_Disruption'
const LIMIT = 10
const CLEANSE_RATE = 0.4

local Rods = {}

local function Cleanse(Target)
    while Target:GetEffect(TAG) do
        task.wait(CLEANSE_RATE)

        local Effect = Target:GetEffect(TAG)
        if not Effect or Target:IsMoving() then
            continue
        end

        if Effect.Amount <= 1 then
            Target:RemoveEffect(Effect.Id)
        else
            Target:ChangeEffect(TAG, -1)
        end
    end
end

function Rods:Impale(Caster, Target)
    if tostring(Target) ~= 'ServerAgentClass' then
        return
    end

    local Effect = Target:GetEffect(TAG)

    -- full of rods, punish
    if Effect and Effect.Amount >= LIMIT then
        Target:RemoveEffect(Effect.Id)
        Target:Hit(Caster, 1.5)
        Target:UseEnergy(100 * Rng:NextNumber(0.9, 1))
        Target:GiveUltimate(-25)

        return
    end

    if Effect then
        Target:ChangeEffect(TAG, 1)
        return
    end

    -- slower attacks per rod
    Target:AddEffect({
        Tag = TAG,
        Type = 'Speed',
        Value = -0.03,
        Limit = LIMIT,
    })

    task.spawn(Cleanse, Target)
end

return Rods
