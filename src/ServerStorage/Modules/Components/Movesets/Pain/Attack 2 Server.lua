--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Rods = require(script.Parent.PainRods)

---- Banshō Ten'in: Jidō, lifts rocks and throws them one by one
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.GenericCaster, _, _, Context): ()
	local AttackStateTime = Ability:FromData("Attack_State_Time")
	local HitData = Ability:FromData("Hit")
	local RockSpeed = Ability:FromData("Rock_Speed")

	local function Throw()
		local From = Caster:GetPivot() * CFrame.new(0, 4, -2)
		local Aim = Context.Target and Context.Target:GetPivot().Position or (From * CFrame.new(0, 0, -10)).Position

		local Rock; do
			Rock = Ability:CreateMovingHitbox(Caster, CFrame.lookAt(From.Position, Aim), vector.create(5, 5, 5), RockSpeed, 1, function(Target)
				Rock:Destroy()

				if Ability:Hit(Caster, Target, HitData) then
					Rods:Impale(Caster, Target)
				end
			end, true)
		end
	end

	local Frames = {
		{0, function()
			Caster:SwitchState("Attacking", AttackStateTime)
		end},
	}

	for i = 1, Ability:FromData("Rocks") do
		table.insert(Frames, {0.5 + i * 0.3, Throw})
	end

	Ability:Begin(Caster, Frames)
end

return Ability
