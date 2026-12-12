--
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client

local Types = require(Shared.Types)
local AbilityClass = require(Client.Classes.Ability)

---- Shinra Tensei 360 push
local Ability = AbilityClass.new(true)

function Ability:Play(Enemy: Types.EnemyClass)
	local Attack_Time = Ability:FromData('Attack_State_Time')

	Ability:Begin(Enemy, {
		{0, function()
			Enemy:SwitchState('Attacking', Attack_Time / (Ability:FromData('Speed') or 1))
		end,},

		{Ability:FromData('Push_Time'), function()
			Ability:Effect('Pain_Attack5', Enemy, Ability:FromData('Radius'))
		end,},
	})
end

return Ability
