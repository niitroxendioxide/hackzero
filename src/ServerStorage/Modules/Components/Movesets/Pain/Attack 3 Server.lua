--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local World = require(Shared.World)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Rods = require(script.Parent.PainRods)

---- Plants rods on the tips of a Y in front of Pain, then Shinra Tensei launches each one along its arm
local Ability = AbilityClass.new()

local Y_ARMS = {math.rad(60), math.rad(-60), math.pi} -- left, right, bottom (bottom points back at Pain)
const ROD_HEIGHT = 2 -- rods fly this high off the ground they were stuck in

function Ability:Play(Caster: Types.GenericCaster): ()
	local AttackStateTime = Ability:FromData("Attack_State_Time")
	local HitData = Ability:FromData("Hit")
	local Speed = Ability:FromData("Rod_Speed")
	local Time = Ability:FromData("Rod_Time")
	local ArmLength = Ability:FromData("Arm_Length")

	local Enraged = Caster:GetHealth() / Caster:GetStat("Max_Health") <= 0.5
	local Count = Ability:FromData(Enraged and "Enraged_Rods" or "Rods")

	local Planted = {}

	Ability:Begin(Caster, {
		{0, function()
			Caster:SwitchState("Attacking", AttackStateTime)
		end},

		{Ability:FromData("Plant_Time"), function()
			local Center = Caster:GetPivot() * CFrame.new(0, 0, -Ability:FromData("Y_Distance"))

			-- enraged doubles up each arm, further out
			for k = 1, Count / #Y_ARMS do
				for _, Angle in Y_ARMS do
					local At = Center * CFrame.Angles(0, Angle, 0) * CFrame.new(0, 0, -ArmLength * k)
					local Ground = workspace:Raycast(At.Position, Vector3.yAxis * -50, World:GetEntityMapParams(false) :: RaycastParams)
					local Y = if Ground then Ground.Position.Y + ROD_HEIGHT else At.Y

					table.insert(Planted, At.Rotation + Vector3.new(At.X, Y, At.Z))
				end
			end

			Ability:Effect("Pain_Attack3", {Planted, ROD_HEIGHT, Ability:FromData("Launch_Time") - Ability:FromData("Plant_Time"), Speed, Time}, true)
		end},

		{Ability:FromData("Launch_Time"), function()
			for _, From in Planted do
				local Rod; do
					Rod = Ability:CreateMovingHitbox(Caster, From, vector.create(3, 4, 5), Speed, Time, function(Target)
						Rod:Destroy()

						if Ability:Hit(Caster, Target, HitData) then
							Rods:Impale(Caster, Target)
						end
					end, true)
				end
			end
		end},
	})
end

return Ability
