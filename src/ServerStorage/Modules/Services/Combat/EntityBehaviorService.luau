----
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Libraries = ServerStorage.Modules.Libraries;
local Shared = ReplicatedStorage.Modules.Shared;

local Ping = require(ServerStorage.Modules.Libraries.Ping)
local GameEnum = require(ReplicatedStorage.Modules.Shared.GameEnum)
local Debugger = require(Shared.Utility.Debugger)
local Enemies = require(Shared.Libraries.Enemies)
local String = require(Shared.Utility.String)

local BehaviorTypes = require(Shared.Types.Behaviors)
local AbilityTypes = require(Shared.Types.Abilities)

local Replicator = require(Libraries.Replicator)
local Agents = require(Libraries.Agents)
local Behaviors = require(Libraries.Behaviors)
local Movesets = require(Libraries.Movesets)
local Targets = require(Libraries.Targets)

local EnemyDatabase = require(Shared.Database.Enemies)

---- Privates
local function CreateBehaviorConnector(): (BehaviorTypes.EntityBehavior, BehaviorTypes.EntityBehaviorState)
    local BehaviorConnector = {}
    local BehaviorState: BehaviorTypes.EntityBehaviorState = {
        EntityId = 0,
        PhaseCount = 0,
        LastUpdate = os.clock(),

        RanPhases = { 
            Base = true
        },
        CurrentPhase = {
            Name = "Base",
            Priority = 0
        },
        LastUsedPattern = {
            Name = "",
            UseCount = 1,
        },
        CurrentPattern = "",
        PatternProgress = 1,

        PatternGap = nil,
        GapLength = 0,
        NextPatternAt = 0,

        Cooldowns = {},
        Skills = {},
        OncePatterns = {},
        Phases = {},
        Patterns = {},
        PatternRanges = {},
        Events = {},
        PatternEntered = {},
        PhasePatterns = {},
    }

    ---
    BehaviorConnector.Event = GameEnum.EntityBehaviorEvent;

    function BehaviorConnector.When(EventId: number, Handler: () -> ())
        if BehaviorState.Events[EventId] ~= nil then
            Debugger:DebugLine("BehaviorConnector.When", `Event {GameEnum.KeyLookup(GameEnum.EntityBehaviorEvent, EventId)}[{EventId}] is already bound.`, 5)

            return
        end

        BehaviorState.Events[EventId] = Handler
    end

    function BehaviorConnector.Phase(Name: string, Priority: number, Condition: () -> ())
        if BehaviorState.Phases[Name] ~= nil then
            Debugger:DebugLine("BehaviorConnector.Phase", `Phase {Name} is already bound to a condition.`, 1)

            return
        end

        
        BehaviorState.PhaseCount += 1;
        BehaviorState.Phases[Name] = {
            Priority = Priority or 0,
            Condition = Condition,
        }
    end

    function BehaviorConnector.DefinePattern(Name: string, Pattern: BehaviorTypes.PatternData)
        if BehaviorState.Patterns[Name] ~= nil then
            Debugger:DebugLine("BehaviorConnector.DefinePattern", `Pattern {Name} already defined.`, 1)

            return
        end

        for _, SkillName in Pattern.Skills do
            if BehaviorState.Skills[SkillName] then
                continue
            end

            BehaviorState.Skills[SkillName] = true
        end

        BehaviorState.Cooldowns[Name] = {
            Time = 0,
            Turns = 0,
        }
        BehaviorState.Patterns[Name] = Pattern
    end

    -- rest Min-Max seconds after a pattern's last attack is over, players get their window there
    function BehaviorConnector.SetPatternGap(Min: number, Max: number)
        BehaviorState.PatternGap = { Min, Max }
    end

    function BehaviorConnector.SetBasePatterns(Patterns: { BehaviorTypes.PatternOption })
        BehaviorConnector.SetPatterns('Base', Patterns)
    end

    function BehaviorConnector.SetPatterns(Phase: string, Patterns: { BehaviorTypes.PatternOption })
        if (BehaviorState.Phases[Phase] == nil and Phase ~= 'Base') then
            Debugger:DebugLine("BehaviorConnector.SetPatterns", `Phase {Phase} not defined.`, 1)

            return
        end

        BehaviorState.PhasePatterns[Phase] = Patterns
    end

    function BehaviorConnector.OnPatternUsed(PatternName: string, Handler: () -> ())
        if BehaviorState.PatternEntered[PatternName] ~= nil then
            Debugger:DebugLine("BehaviorConnector.OnPatternUsed", `Pattern event {PatternName} is already bound.`, 1)

            return
        end

        BehaviorState.PatternEntered[PatternName] = Handler;
        
        if not BehaviorState.Events[GameEnum.EntityBehaviorEvent.PatternUsed] then
            BehaviorConnector.When(GameEnum.EntityBehaviorEvent.PatternUsed, function(PatternUsedEvent: string)
                for State, Handler in BehaviorState.PatternEntered do
                    if State == PatternUsedEvent then
                        Handler()
                    end
                end
            end)
        end
    end
    
    return BehaviorConnector :: BehaviorTypes.EntityBehavior, BehaviorState :: BehaviorTypes.EntityBehaviorState
end

local function RunEvent(Behavior: BehaviorTypes.EntityBehaviorState, EventId: number, ...)
    if not Behavior.Events[EventId] then
        return
    end

    task.spawn(Behavior.Events[EventId], ...)
end

local function CreateState(Entity: AbilityTypes.ServerEnemy): (BehaviorTypes.EntityState)
    local EntityState = {}

    EntityState.Health = function()
        return Entity:GetHealth()
    end

    EntityState.HealthPercent = function()
        local Hp, Max = Entity:GetHealth(), Entity:GetStat("Max_Health")

        return math.floor((Hp / Max) * 100)
    end

    local function ActiveAgents()
        local List = {}
        for _, Player in Players:GetPlayers() do
            local Agent = Agents:GetCurrentActive(Player:GetAttribute('ReplicationId'))
            if Agent and Agent:IsActive() then
                table.insert(List, Agent)
            end
        end

        return List
    end

    local function IsNear(Agent, Range: number): boolean
        return (Agent:GetPivot().Position - Entity:GetPivot().Position).Magnitude <= Range
    end

    EntityState.TargetsNear = function(Range: number)
        local Count = 0
        for _, Agent in ActiveAgents() do
            if IsNear(Agent, Range) then
                Count += 1
            end
        end

        return Count
    end

    local NearSince = {}
    EntityState.TimeNear = function(Range: number)
        local Longest = 0
        local Now = os.clock()
        local Seen = {}

        for _, Agent in ActiveAgents() do
            if IsNear(Agent, Range) then
                NearSince[Agent] = NearSince[Agent] or Now
                Seen[Agent] = true
                Longest = math.max(Longest, Now - NearSince[Agent])
            end
        end

        -- whoever left the range (or swapped out) starts over
        for Agent in NearSince do
            if not Seen[Agent] then
                NearSince[Agent] = nil
            end
        end

        return Longest
    end

    return EntityState :: BehaviorTypes.EntityState
end

local function EntityCanAttackTarget(Entity: AbilityTypes.ServerEnemy): boolean
    local EntityTarget = Entity:GetTarget()
    if EntityTarget == nil then
        return false --, "No Target"
    end

    if Entity.__Status:IsKnocked() or not Entity:IsAlive() or Entity.__Movement.__World_Speed <= 0 or Entity.__Status:IsAirborne() then
		return false --, 'Knocked'
	end

    if Entity:GetState() == 'Attacking' then
        return false --, 'Already attacking'
    end

    -- mid dash/run, the client wouldn't stop it for the attack
    if Entity:IsAbilityMoving() then
        return false
    end

    if not Targets:CanAttackTarget(EntityTarget, Entity) then
        return false --, "same"
    end

    if EntityTarget:HasTag("Invulnerability") or Entity:IsGrabbed() then
		return false --, "Target denied (Invulnerable, Grabbed)"
	end

    local Params = RaycastParams.new()
	Params.FilterDescendantsInstances = {workspace.Camera.Destructibles}
	Params.FilterType = Enum.RaycastFilterType.Include

	local At = Entity:GetPivot()
	local LookAt = CFrame.lookAt(At.Position, EntityTarget:GetPivot().Position)
	local LookAtRay = workspace:Raycast(At.Position, LookAt.LookVector * 1000, Params)
	if LookAtRay then
		return false --, "Behind structure"
	end

    return true
end

local function UpdateEntityBehavior(Behavior: BehaviorTypes.EntityBehaviorState, Entity: AbilityTypes.ServerEnemy)
    local EntityName = Entity.__Name
    local NewPhase, CurrentPriority = 'Base', 0;
    for PhaseName, PhaseData in Behavior.Phases do
        local Priority = PhaseData.Priority;
        
        if Priority > CurrentPriority and PhaseData.Condition() and (Behavior.RanPhases[PhaseName] ~= true) then
            NewPhase = PhaseName
            CurrentPriority = Priority
        end
    end

    if NewPhase ~= 'Base' then
        Behavior.RanPhases[NewPhase] = true
        Behavior.OncePatterns = {}
        Behavior.CurrentPhase = {
            Name = NewPhase,
            Priority = CurrentPriority,
        }

        RunEvent(Behavior, GameEnum.EntityBehaviorEvent.PhaseEntered, NewPhase, Entity);
    end

    ---
    local CurrentPhaseId = Behavior.CurrentPhase.Name
    local PhasePatternPool = Behavior.PhasePatterns[CurrentPhaseId]

    -- the gap only starts counting once the last attack is over
    local NoPattern = string.len(Behavior.CurrentPattern) <= 0
    if NoPattern and Entity:GetState() ~= 'Idle' then
        Behavior.NextPatternAt = os.clock() + Behavior.GapLength
    end

    local Resting = NoPattern and os.clock() < Behavior.NextPatternAt

    -- conditional patterns jump in as long as the current one hasn't started yet
    local NotStarted = (NoPattern and not Resting) or (not NoPattern and Behavior.PatternProgress == 1)
    for _, PatternObject in PhasePatternPool do
        local PatternData = Behavior.Patterns[PatternObject.Name]
        if not PatternData.Condition then
            continue
        end

        -- always run it, conditions can be tracking things over time
        local Passed = PatternData.Condition()
        local OnCooldown = typeof(PatternData.CooldownTime) == 'number' and (os.clock() - Behavior.Cooldowns[PatternObject.Name].Time < PatternData.CooldownTime)

        if Passed and NotStarted and not OnCooldown and Behavior.CurrentPattern ~= PatternObject.Name then
            Behavior.PatternProgress = 1
            Behavior.CurrentPattern = PatternObject.Name
            Behavior.Cooldowns[PatternObject.Name].Time = os.clock()

            RunEvent(Behavior, GameEnum.EntityBehaviorEvent.PatternUsed, PatternObject.Name)
            NotStarted = false
        end
    end

    if string.len(Behavior.CurrentPattern) <= 0 then
        if Resting then
            return
        end

        local Choices = {}
        local SinglePattern = #PhasePatternPool == 1

        for Index, PatternObject in PhasePatternPool do
            local PatternData = Behavior.Patterns[PatternObject.Name]
            local MaxChainUsages = (PatternData.MaxChainUsages or 0)
            local LastPatternPickedTime = Behavior.Cooldowns[PatternObject.Name].Time

            if typeof(PatternData.CooldownTime) == 'number' and (os.clock() - LastPatternPickedTime < PatternData.CooldownTime) then
                continue
            end

            -- skip in case the patern will be used too many times
            if (Behavior.LastUsedPattern.Name == PatternObject.Name) 
                and (Behavior.LastUsedPattern.UseCount + 1) > (1 + MaxChainUsages) 
                and (not SinglePattern) 
            then
                continue
            end

            if Behavior.OncePatterns[PatternObject.Name] then
                continue
            end

            if PatternData.Condition then
                continue
            end
            
            for _= 1, math.max(PatternObject.Weight or 1, 1) do
                table.insert(Choices, Index)
            end
        end

        local RandomIndex = Choices[math.random(1, #Choices)]
        if #Choices == 0 then
            RandomIndex = 1;
        end

        local Pattern = PhasePatternPool[RandomIndex]
        if Pattern.Once then
            Behavior.OncePatterns[Pattern.Name] = true;
        end

        Behavior.PatternProgress = 1;
        Behavior.CurrentPattern = Pattern.Name;

        RunEvent(Behavior, GameEnum.EntityBehaviorEvent.PatternUsed, Pattern.Name);

        ---
        local PatternCooldownTime = Behavior.Patterns[Behavior.CurrentPattern].CooldownTime;
        if typeof(PatternCooldownTime) == 'number' then
            Behavior.Cooldowns[Behavior.CurrentPattern].Time = os.clock()
        end
    end

    local CurrentPatternData = Behavior.Patterns[Behavior.CurrentPattern]
    local PatternRange = (Behavior.PatternRanges[Behavior.CurrentPattern] or 10)

    local CanAttack = EntityCanAttackTarget(Entity)
    if CanAttack then
        local EntityTarget = Entity:GetTarget()
        local InRange = (EntityTarget:GetPivot().Position - Entity:GetPivot().Position).Magnitude <= PatternRange
        if not InRange then
            return;
        end

        local Moveset = Movesets:Get(EntityName, true)
        local CurrentIndex = Behavior.PatternProgress
        local SkillName = CurrentPatternData.Skills[CurrentIndex]
        local NextSkill = CurrentPatternData.Skills[CurrentIndex + 1]

        -- Begin would refuse it, and the clients would play an attack the server never runs
        if Moveset:IsOnCooldown(Entity, SkillName) or not Moveset:Verify(Entity, SkillName) then
            return
        end

        Targets:MarkTarget(EntityTarget, Entity)

        Behavior.PatternProgress += 1;

        if NextSkill == nil then
            Targets:FreeTarget(EntityTarget)

            local IsSame = Behavior.LastUsedPattern.Name == Behavior.CurrentPattern
            if IsSame then
                Behavior.LastUsedPattern.UseCount += 1;
            else
                Behavior.LastUsedPattern.Name = Behavior.CurrentPattern;
                Behavior.LastUsedPattern.UseCount = 1;
            end
            
            Behavior.CurrentPattern = ''

            local Gap = Behavior.PatternGap
            Behavior.GapLength = if Gap then Gap[1] + math.random() * (Gap[2] - Gap[1]) else 0
            Behavior.NextPatternAt = os.clock() + Behavior.GapLength
        end

        -- A recruit has no player to wait on, nothing about it is client-predicted.
        local TargetPing = if EntityTarget.__Player_Assigned then Ping:Get(EntityTarget.__Player_Assigned) else 0
        local AttackerId = Entity:GetId()
		local ReplicationSkillId = Moveset:GetSkillId(SkillName)

		Targets:RefreshLastAttackedTime(EntityTarget, Entity)
		Replicator:EnemyUseSkill(AttackerId, ReplicationSkillId, 'Begin', EntityTarget)

		task.delay(TargetPing, function()
            Moveset:Begin(SkillName, Entity, {
                Target = EntityTarget,
            })
		end)
    end
end

----
local Service = {
    BehaviorStates = {} :: { BehaviorTypes.EntityBehaviorState },
    BehaviorDefault = {} :: { {EntityId: number, UpdateClock: number} },

    BehaviorRanChecks = {},
}

function Service:Init()

    local LastUpdate = os.clock()

    RunService.Heartbeat:Connect(function(_: number)
        local Delta = os.clock() - LastUpdate
        if (Delta < 1 / 16) then
            return
        end

        LastUpdate = os.clock()

        for Index = #Service.BehaviorDefault, 1, -1 do
            local Default = Service.BehaviorDefault[Index];
            local Entity = Enemies:GetEnemy(Default.EntityId)
            if Entity == nil or not Entity:IsAlive() then
                table.remove(Service.BehaviorStates, Index)

                continue
            end


            local TimeSinceLastUpdate = os.clock() - Default.UpdateClock
            if (TimeSinceLastUpdate) >= 1 then
                Default.UpdateClock = os.clock()

                Entity:Attack()
            end
        end


        for Index = #Service.BehaviorStates, 1, -1 do
            local Behavior = Service.BehaviorStates[Index];
            local Entity = Enemies:GetEnemy(Behavior.EntityId)

            if Entity == nil or not Entity:IsAlive() then
                table.remove(Service.BehaviorStates, Index)

                continue
            end

            ---
            if (os.clock() - Behavior.LastUpdate) < 1 / 8 then
                continue
            end

            Behavior.LastUpdate = os.clock()

            UpdateEntityBehavior(Behavior, Entity)
        end
    end)

end

function Service:InitializeBehaviors(Entity: AbilityTypes.ServerEnemy)
    local EntityBehaviorId = Entity.__Name
    local BehaviorLoader = Behaviors:GetBehavior(EntityBehaviorId)
    local EntityState = CreateState(Entity)
    local Connector, BehaviorState = CreateBehaviorConnector()
    
    if BehaviorLoader == nil then
        table.insert(Service.BehaviorDefault, {
            EntityId = Entity:GetId(),
            UpdateClock = os.clock()
        })

        return
    end

    local MovesetInformation = EnemyDatabase:GetMovesetData(EntityBehaviorId)

    BehaviorLoader(Connector, EntityState)

    if Service.BehaviorRanChecks[EntityBehaviorId] ~= true then
        Service.BehaviorRanChecks[EntityBehaviorId] = true

        for StoredSkillName in BehaviorState.Skills do
            local Normalized = String:NormalizeSkillName(StoredSkillName)

            for RealName in MovesetInformation do
                if String:NormalizeSkillName(RealName) == Normalized and (RealName ~= StoredSkillName) then
                    Debugger:DebugLine(`{EntityBehaviorId}_Behavior`, `"{StoredSkillName}" isn't a valid skill. Did you mean "{RealName}"?`)
                end
            end
        end
    end

    for PatternId, Pattern in BehaviorState.Patterns do
        local FirstSkill = Pattern.Skills[1];
        local Range = 10;

        if MovesetInformation[FirstSkill] ~= nil and MovesetInformation[FirstSkill].Base ~= nil then
            Range = (MovesetInformation[FirstSkill].Base.Range or Range)
        end
        
        BehaviorState.PatternRanges[PatternId] = Range
    end

    if BehaviorState.PhasePatterns.Base == nil then
        Debugger:WarnLine("EntityBehavior", `{EntityBehaviorId} behavior was not given a Base pattern.`, 1)
    end

    BehaviorState.EntityId = Entity:GetId()
    table.insert(Service.BehaviorStates, BehaviorState)
end

return Service