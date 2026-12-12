--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Orbs = require(script.Parent.PainOrbs)

---- Shinra Tensei: fast, short-lived orb projectile
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.GenericCaster): ()
	Orbs:Play(Ability, Caster)
end

return Ability
