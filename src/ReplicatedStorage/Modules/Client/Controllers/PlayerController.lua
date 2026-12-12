--
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local UserInputService = game:GetService('UserInputService')
local RunService = game:GetService('RunService')
local Players = game:GetService('Players')

--
local Player = Players.LocalPlayer

local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client

local Animation = require(ReplicatedStorage.Modules.Client.Libraries.Animation)
local Enemies = require(ReplicatedStorage.Modules.Shared.Libraries.Enemies)
local Types = require(Shared.Types)
local AgentTypes = require(Shared.Types.Agents)
local Math = require(Shared.Utility.Math)
local Trove = require(Shared.Utility.Trove)
local Inputs = require(Client.Libraries.Inputs)
local AgentClass = require(Client.Classes.Agent)

local CameraLibrary = require(Client.Libraries.Camera)
local CharacterLibrary = require(Client.Libraries.Characters)
local CutscenesLibrary = require(Client.Libraries.Cutscenes)
local Settings = require(Client.Packages.Settings)
local TargetStates = require(Client.States.Targets)


local Match = require(Client.Controllers.MatchController)
local Replicator = require(Client.Controllers.ReplicationController)

local GameEnum = require(Shared.GameEnum)
local Places = require(Shared.Places)
local UIGroups = require(Client.Libraries.UIGroups)
local NavStates = require(Client.States.Navigation)
local SwapPackage = require(Client.Components.Movesets.Swap)

--
local M1_DRIFT_SPEED = 10

-- sticks never rest at exactly 0, anything under this is treated as let go
local STICK_DEADZONE = 0.2

local INPUT_DIRECTIONS = {
	['Front'] = Vector3.new(0, 0, -1),
	['Back'] = Vector3.new(0, 0, 1),
	['Left'] = Vector3.new(-1, 0, 0),
	['Right'] = Vector3.new(1, 0, 0)
}

local Controller = {
	__HeldKeys = {},
	__Trove = Trove.new(),
	__CurrentMovementVector = Vector3.zero,
	__Dead = false,
	__Shiftlock = false,
	-- Last movement byte the server was told about. The render loop below is the
	-- single place that decides whether we are moving, and it only sends when
	-- this changes.
	__LastMovementByte = nil :: number?,
}

function Controller:Init(): ()
	NavStates:Set("CanInteract", true)

	local FightEnabled = Places:CanFight()
	if FightEnabled then
		Controller:SetupKeybinds();
	else
		CameraLibrary:SetTargetPart("HumanoidRootPart")
		UserInputService.InputBegan:Connect(function(Obj: InputObject, GP: boolean)
			if GP then return end
			if Obj.KeyCode == Enum.KeyCode.LeftControl then
				Controller.__Shiftlock = not Controller.__Shiftlock
			end
		end)
	end

	local RunningTrack = nil;

	local EnemyUpdateTime = os.clock()
	RunService.Heartbeat:Connect(function(rawDelta: number)
		if (os.clock() - EnemyUpdateTime) < 1 / 24 then
			return
		end

		local Delta = os.clock() - EnemyUpdateTime
		EnemyUpdateTime = os.clock()

		for _, Enemy in Enemies:GetAll() do
			Enemy:Update(Delta)
		end
	end)

	RunService.Heartbeat:Connect(function(rawDelta: number)
		for _, Data in CharacterLibrary.__Player_Data do
			for Id, Agent in Data.List do
				if Data.Active == Id then
					local Player = Agent.__Player_Assigned;
					local PlayerCharacter = Player.Character;
					if PlayerCharacter then
						PlayerCharacter:PivotTo(Agent:GetPivot())
					end
				end

				Agent:Update(rawDelta)
			end
		end
	end)

	RunService:BindToRenderStep('PlayerControllerMainLoop', Enum.RenderPriority.Camera.Value, function(Delta: number)
		if not FightEnabled then
			local Character = Player.Character
			if not Character then return end

			local Humanoid = Character:FindFirstChild("Humanoid") :: Humanoid
			if not Humanoid then return end

			local Direction = Humanoid.MoveDirection.Magnitude;
			if RunningTrack == nil then
				RunningTrack = Animation:Play(Character, ReplicatedStorage.Assets.Animations.General.Movement.Jog, 0.1, 1, 1.6)
			end

			local MovementBlocked = Player:HasTag("InParty") or NavStates:Get('Movement_Locked')
			local IsHoldingRun = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL2)

			if MovementBlocked then
				Humanoid.WalkSpeed = 0
				Humanoid.JumpPower = 0
			else
				Humanoid.WalkSpeed = 16 + (if IsHoldingRun then 16 else 0)
				Humanoid.JumpPower = 50
			end

			--
			CameraLibrary:SetSubject(Character)
			CameraLibrary:Update(Delta)

			if RunningTrack ~= nil then
				if IsHoldingRun and Direction > 0 and not (MovementBlocked) then
					RunningTrack:AdjustWeight(1)
				else
					RunningTrack:AdjustWeight(0)
				end
			end

			if Controller.__Shiftlock then
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			elseif UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) then
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			else
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end

			return
		end

		local CurrentCharacter = CharacterLibrary:GetCurrent(Player:GetAttribute("ReplicationId"))
		local Direction = Inputs:IsMobile() and Inputs:GetMovementVector() or Controller:GetCurrentMovementDirection()


		if CurrentCharacter == nil then
			return
		end

		local Active = NavStates:Get('IsOnEndScreen') or UIGroups:IsActive("MenuGui", "IngameMenu")
		local HoldingKeys = not(UserInputService:IsKeyDown(Enum.KeyCode.Tab)) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)

		if HoldingKeys and not(Active) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end

		debug.profilebegin('Camera')

		workspace.CurrentCamera.CameraSubject = CurrentCharacter.__Character.Humanoid
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom

		CameraLibrary:SetSubject(CurrentCharacter:GetModel())
		CameraLibrary:Update(Delta)

		debug.profileend()

		if Controller.__Dead or not Match:HasBegun() then return end

		debug.profilebegin('Moving character')
		local CharacterState = CurrentCharacter:GetState()
		if CharacterState == "Attacking" then
			CameraLibrary:ChangePartTrackingType(2)
		else
			CameraLibrary:ChangePartTrackingType(1)
		end

		local CanAction = CurrentCharacter:GetState() ~= 'Attacking' and not CurrentCharacter:HasTag('Movlock') and not CurrentCharacter:HasTag('Switching')
		local CanDrift = CharacterState == 'Attacking' and CurrentCharacter:GetCurrentSkill() == 'Basic_Attack'
			and Direction.Magnitude > 0 and not CutscenesLibrary:IsInCutscene()

		CurrentCharacter:SetDrift(if CanDrift and CurrentCharacter:IsAlive() then Direction.Unit * M1_DRIFT_SPEED else Vector3.zero)

		if CurrentCharacter:IsAlive() then
			if (Direction.Magnitude > 0 and not CutscenesLibrary:IsInCutscene()) and CanAction then
				CurrentCharacter:Look(Direction.Unit)
				CurrentCharacter:Move()
			else
				CurrentCharacter:Stop()

				local CameraLook = CameraLibrary:HorizontalVector()
				local AimingM1 = CharacterState == 'Attacking' and CurrentCharacter:GetCurrentSkill() == 'Basic_Attack'
					and Settings:Get('Aim_With_Camera', 'QOL') == true and not TargetStates.Current_Target

				if CameraLook.Magnitude > 0 and not CutscenesLibrary:IsInCutscene() then
					if CharacterState == 'Idle' and CanAction then
						CurrentCharacter:Look(CameraLook.Unit)
					elseif AimingM1 then
						CurrentCharacter:Look(CameraLook.Unit, false, true)
					end
				end
			end

			CurrentCharacter.__Swapped = false
		else
			if CharacterLibrary:GetAliveCount() <= 0 then
				Controller.__Dead = true
				CurrentCharacter:Stop()

				Replicator:DeclareDead()

				return
			end

			if not(CurrentCharacter.__Locked) and not CurrentCharacter.__Swapped then
				CurrentCharacter.__Swapped = true
				SwapPackage:Play(CurrentCharacter, 'Swap Forth', 'Begin')
			end
		end

		debug.profileend()

		Controller:ReplicateMovementState(CurrentCharacter)

		local At = CurrentCharacter:GetPivot()

		Replicator:Replicate(GameEnum.Replication.Rotate, CurrentCharacter:GetRotation())
		Replicator:Replicate(GameEnum.Replication.PivotTo, CurrentCharacter:GetPivot())

		--local Ping = Players.LocalPlayer:GetNetworkPing()
		task.delay(Replicator:GetPing(), function()
			CurrentCharacter.__ServerLocation = At
		end)
	end)
end

--[[
	Tell the server about our movement state, but only when it actually changes.

	Previously Move/Stop were fired from the raw movement keybinds while the
	render loop decided movement from a stricter set of conditions (cutscene,
	Movlock, Switching, Attacking, alive). The two disagreed, and the server
	acted on the keybind version -- moving characters that were not moving.
	Reading the agent back after the loop's own Move()/Stop() call makes the
	packet a report of what happened rather than a guess.
]]
function Controller:ReplicateMovementState(CurrentCharacter: AgentTypes.AgentClass)
	local _, AgentId = CharacterLibrary:GetCurrent(Player:GetAttribute("ReplicationId"))
	if not AgentId then
		return
	end

	local Moving = CurrentCharacter:IsMoving() == true
	local Byte = Math:EncodeMovementByte(AgentId, Moving, CurrentCharacter:GetKey('Sprint') == true, CurrentCharacter:GetKey('Jog') == true)

	if Byte == Controller.__LastMovementByte then
		return
	end

	Controller.__LastMovementByte = Byte

	Replicator:Replicate(Moving and GameEnum.Replication.Move or GameEnum.Replication.Stop)
end

function Controller:AddAgent(Name: string)
	local NewCharacter = AgentClass.new(Name)

	NewCharacter:Init(Player)
	NewCharacter:SetVisible(false)

	CharacterLibrary:Add(Player:GetAttribute("ReplicationId"), NewCharacter)
end

-- read every frame: change events can be missed (game processed, device swaps), which left you walking
local function GetStickVector(): Vector3
	for _, Input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if Input.KeyCode == Enum.KeyCode.Thumbstick1 then
			local Stick = Vector3.new(Input.Position.X, 0, -Input.Position.Y)

			return if Stick.Magnitude > STICK_DEADZONE then Stick.Unit else Vector3.zero
		end
	end

	return Vector3.zero
end

function Controller:GetCurrentMovementDirection(): Vector3
	local Vector = if Inputs:GetDevice() == GameEnum.Device.Console then GetStickVector() else Controller.__CurrentMovementVector

	return workspace.CurrentCamera.CFrame:VectorToWorldSpace(Vector) * Vector3.new(1, 0, 1)
end

function Controller:ForCharacters(Callback: (Character: Types.CharacterClass) -> ())

	for _, Character in CharacterLibrary:GetCharacters(Player:GetAttribute("ReplicationId")) do
		Callback(Character)
	end

end

function Controller:SetupKeybinds()
	for Key, Direction in INPUT_DIRECTIONS do
		Inputs:Bind('Move_'..Key, {
			Release = true,
			Callback = function(State: 'Begin' | 'End')
				if State == 'Begin'  and not Controller.__HeldKeys[Key] then
					Controller.__HeldKeys[Key] = true
					Controller.__CurrentMovementVector += Direction
				elseif Controller.__HeldKeys[Key] then
					Controller.__HeldKeys[Key] = false
					Controller.__CurrentMovementVector -= Direction
				end
			end,
		})
	end

	Inputs:Bind('Jog', {
		Release = false,
		Callback = function(_: 'Begin' | 'End')
			Controller:ForCharacters(function(Character)
				Character:SetKey('Jog')
			end)
		end,
	})

	Inputs:Bind('Sprint', {
		Release = false,
		Callback = function(_: 'Begin' | 'End')
			-- Sprint implies Jog: from a standing stop the first press turns on
			-- Jog and is otherwise swallowed.
			Controller:ForCharacters(function(Character)
				if not Character:GetKey('Jog') then
					Character:SetKey('Jog')

					return
				end

				Character:SetKey('Sprint')
			end)
		end,
	})

	Inputs:Bind('TESTING', {
		Release = false,
		Callback = function(_: 'Begin' | 'End')
			(CharacterLibrary:GetCurrent(Player:GetAttribute("ReplicationId")) :: AgentTypes.AgentClass):SwitchState('Attacking', .5)
		end,
	})
end

return Controller
