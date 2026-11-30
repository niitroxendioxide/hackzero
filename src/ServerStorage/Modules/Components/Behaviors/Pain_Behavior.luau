local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Types = require(Shared.Types.Behaviors)

return function(Behavior: Types.EntityBehavior, _State: Types.EntityState)

    -- // Patterns
    Behavior.DefinePattern('ShinraTensei', {
        Skills = {'Attack 1'},
    })

    Behavior.DefinePattern('Bansho', {
        Skills = {'Attack 2'},
        Interruptible = true,
    })

    -- Chibaku Tensei stage (~30% hp) goes here later as a Behavior.Phase

    Behavior.SetBasePatterns({
        { Name = 'ShinraTensei', Weight = 1 },
        { Name = 'Bansho', Weight = 1 },
    })
end
