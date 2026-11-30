--
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Client = ReplicatedStorage.Modules.Client
local Shared = ReplicatedStorage.Modules.Shared

--
local World = require(ReplicatedStorage.Modules.Shared.World)
local Mock = require(Shared.Utility.Mock)
local Settings = require(Client.Packages.Settings)
local ForgeVFX = require(ReplicatedStorage.Packages.ForgeVFX)

local Non_Effects = {'Indicator', 'EnemyStats', 'Barrier', 'Warning', 'Corrupted'}
local Effects = {
	__Cached = {},

	-- Effects that change the world rather than decorate it (VFX/Maps), so they still run
	-- with the VisualEffects setting off.
	__World_Effects = {} :: {[string]: boolean},
}

function Effects:Init()
	local MapsFolder = Client.Components.VFX:FindFirstChild('Maps')

	for _, Effect in Client.Components.VFX:GetDescendants() do
		if Effect:IsA('ModuleScript') then
			local Success, Required = pcall(require, Effect)

			if Success and typeof(Required) == 'function' then
				Effects.__Cached[Effect.Name] = Required

				if MapsFolder and Effect:IsDescendantOf(MapsFolder) then
					Effects.__World_Effects[Effect.Name] = true
				end
			else
				warn('Error when loading effect component:', Effect.Name)
			end
		end
	end

	ForgeVFX:init();
end

function Effects:Play(Name: string, ...)
	--
	local HasVFXEnabled = Settings:Get("VisualEffects", "Graphics")
	if not table.find(Non_Effects, Name) and not Effects.__World_Effects[Name] and not(HasVFXEnabled) then
		return
	end

	local Module = Effects.__Cached[Name]

	if not Module then
		return
	end

	local Args = {...};

	task.spawn(function()
		Module(table.unpack(Args))
	end)
end

function Effects:PlaySerial(Name: string, ...)
	--
	local HasVFXEnabled = Settings:Get("VisualEffects", "Graphics")
	if not(HasVFXEnabled) then
		return Mock;
	end

	local Module = Effects.__Cached[Name]

	if not Module then
		return
	end

	local Args = {...};

	return Module(table.unpack(Args))
end

return Effects
