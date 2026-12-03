local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Types = require(Shared.Types.Behaviors)

return function(Behavior: Types.EntityBehavior, State: Types.EntityState)

    -- // Patterns
    Behavior.DefinePattern('ShinraTensei', {
        Skills = {'Attack 1'},
    })

    Behavior.DefinePattern('Bansho', {
        Skills = {'Attack 2'},
        Interruptible = true,
    })

    Behavior.DefinePattern('RodBurst', {
        Skills = {'Attack 3'},
    })

    Behavior.DefinePattern('PullStab', {
        Skills = {'Attack 4'},
    })

    -- combos
    Behavior.DefinePattern('PullPush', {
        Skills = {'Attack 4', 'Attack 1'},
    })

    Behavior.DefinePattern('RodsAndRocks', {
        Skills = {'Attack 3', 'Attack 2'},
    })

    Behavior.DefinePattern('DoublePush', {
        Skills = {'Attack 1', 'Attack 1'},
    })

    --- // Phase changes
    Behavior.Phase('Enraged', 1, function()
        return State.HealthPercent() <= 50
    end)

    -- Chibaku Tensei stage (~30% hp) goes here later as a Behavior.Phase

    --- // Patterns
    Behavior.SetBasePatterns({
        { Name = 'ShinraTensei', Weight = 2 },
        { Name = 'Bansho', Weight = 1 },
        { Name = 'RodBurst', Weight = 2 },
        { Name = 'PullStab', Weight = 2 },
        { Name = 'PullPush', Weight = 1 },
        { Name = 'DoublePush', Weight = 1 },
    })

    Behavior.SetPatterns('Enraged', {
        { Name = 'ShinraTensei', Weight = 1 },
        { Name = 'Bansho', Weight = 1 },
        { Name = 'RodBurst', Weight = 1 },
        { Name = 'PullPush', Weight = 2 },
        { Name = 'RodsAndRocks', Weight = 2 },
        { Name = 'DoublePush', Weight = 1 },
    })
end
