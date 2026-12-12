--
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client

local Types = require(Shared.Types)
local AbilityClass = require(Client.Classes.Ability)

---- Shinra Tensei burst: same charge as Attack 1, the server sends the 3 shots
local Ability = AbilityClass.new(true)

function Ability:Play(Enemy: Types.EnemyClass)
	local Attack_Time = Ability:FromData('Attack_State_Time')

	Ability:Begin(Enemy, {
		{0, function()
			Enemy:SwitchState('Attacking', Attack_Time / (Ability:FromData('Speed') or 1))

			Ability:PlayAnimation(Enemy, 'Pain.Abilities.ShinraTenseiBasic', {
				Speed = Ability:FromData('Animation_Speed'),
				Fade = .1,
				Active_Time = Attack_Time,
			})

			-- the shots come from the server (Attack 6 fires 3)
			Ability:Effect('Pain_Attack1', Enemy, 'Charge')
		end,},
	})
end

return Ability
