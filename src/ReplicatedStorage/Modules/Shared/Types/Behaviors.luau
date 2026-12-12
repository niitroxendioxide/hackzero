local AbilityTypes = require(script.Parent.Abilities)


export type PatternData = {
    -- Skill list, in order of usage.
    Skills: { string },
    
    CooldownTime: number,
    Cooldown: number?,
    MaxChainUsages: number?,
    SkillsRandomized: boolean,

    -- Whether the sequence can be interrupted by causing dazed state on the opponent
    Interruptible: boolean,

    -- Checked every behavior tick: when true it's picked over the random ones, and it's never picked randomly
    Condition: (() -> (boolean))?,
}

export type PatternOption = {
    Once: boolean,
    Name: string,
    Weight: number,
}

export type EntityEvent = number;

export type EntityBehavior = {
    Event: {
        PhaseEntered: number,
        PatternUsed: number,
    },

    ---
    When: (Event: EntityEvent, fn: (...any) -> ()) -> (),

    Phase: (Name: string, Priority: number, Condition: () -> ()) -> (),
    DefinePattern: (Name: string, Pattern: PatternData) -> (),

    SetPatternGap: (Min: number, Max: number) -> (),
    SetBasePatterns: (PatternList: { PatternOption }) -> (),
    SetPatterns: (Phase: string, PatternList: { PatternOption }) -> (),

    OnPatternUsed: (PatterName: string, Handler: () -> ()) -> (),
}

export type EntityState = {
    Health: () -> (number),
    HealthPercent: () -> (number),

    -- active player agents within Range
    TargetsNear: (Range: number) -> (number),
    -- longest time any player agent has stayed within Range, call it every tick so it keeps track
    TimeNear: (Range: number) -> (number),
}

export type EntityBehaviorState = {
    EntityId: number,
    PhaseCount: number,
    LastUpdate: number,

    RanPhases: {
        [string]: boolean,
    },
    
    Cooldowns: {
        [string]: { Time: number, Turns: number, }
    },
    Skills: {
        [string]: boolean,
    },
    OncePatterns: {[string]: boolean},
    LastUsedPattern: {
        Name: string,
        UseCount: number,
    },
    CurrentPattern: string,
    PatternProgress: number,

    PatternGap: { number }?,
    GapLength: number,
    NextPatternAt: number,
    CurrentPhase: {
        Name: string,
        Priority: number,
    },


    Phases: {
        [string]: {
            Priority: number,
            Condition: () -> (boolean)
        },
    },
    Patterns: { [string]: PatternData },
    PatternRanges: {
        { string | number }
    },
    Events: {
        [number]: () -> (),
    },
    PhasePatterns: {
        [string]: { PatternOption }
    },
}

return 0