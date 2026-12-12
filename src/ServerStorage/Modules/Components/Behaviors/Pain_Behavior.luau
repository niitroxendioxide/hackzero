local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Types = require(Shared.Types.Behaviors)

return function(Behavior: Types.EntityBehavior, State: Types.EntityState)

    -- // Patterns
    Behavior.DefinePattern('Push', {
        Skills = {'Attack 1', 'Attack 1'},
    })

    Behavior.DefinePattern('Bansho', {
        Skills = {'Attack 2'},
        Interruptible = true,
    })

    Behavior.DefinePattern('RodTrap', {
        Skills = {'Attack 3', 'Attack 1'},
    })

    Behavior.DefinePattern('PullStab', {
        Skills = {'Attack 4'},
    })

    -- push them away, burst them on the way out, pull them back in
    Behavior.DefinePattern('Repel', {
        Skills = {'Attack 5', 'Attack 6', 'Attack 4'},
    })

    Behavior.DefinePattern('Barrage', {
        Skills = {'Attack 6', 'Attack 2'},
    })

    Behavior.DefinePattern('RodPull', {
        Skills = {'Attack 3', 'Attack 4'},
    })

    -- 360 push when crowded, or when someone hugs Pain for too long
    Behavior.DefinePattern('AlmightyPush', {
        Skills = {'Attack 5'},
        CooldownTime = 8,
        Condition = function()
            local Crowded = State.TargetsNear(26) >= 2
            local Camping = State.TimeNear(14) >= 4

            return Crowded or Camping
        end,
    })

    -- players get their window here, between patterns
    Behavior.SetPatternGap(3, 4)

    --- // Phase changes
    Behavior.Phase('Enraged', 1, function()
        return State.HealthPercent() <= 50
    end)

    -- Chibaku Tensei stage (~30% hp) goes here later as a Behavior.Phase

    --- // Patterns
    Behavior.SetBasePatterns({
        { Name = 'Push', Weight = 2 },
        { Name = 'Bansho', Weight = 1 },
        { Name = 'RodTrap', Weight = 1 },
        { Name = 'PullStab', Weight = 2 },
        { Name = 'Repel', Weight = 1 },
        { Name = 'AlmightyPush' },
    })

    Behavior.SetPatterns('Enraged', {
        { Name = 'Push', Weight = 1 },
        { Name = 'Bansho', Weight = 1 },
        { Name = 'RodTrap', Weight = 1 },
        { Name = 'Repel', Weight = 2 },
        { Name = 'Barrage', Weight = 2 },
        { Name = 'RodPull', Weight = 1 },
        { Name = 'AlmightyPush' },
    })
end
