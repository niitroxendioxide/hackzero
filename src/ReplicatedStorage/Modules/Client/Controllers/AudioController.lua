local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

-- imports
local Shared = ReplicatedStorage.Modules.Shared
local _Client = ReplicatedStorage.Modules.Client

local GameEnum = require(Shared.GameEnum)
--
local Controller = {}

-- Constants
local AUDIO_CATEGORIES = {
    "Effects",
    "Voices",
    "Music",
    "Ambience",
}

local AUDIO_PRIORITY = {'High', 'Medium', 'Low'}

-- How long to wait for the engine's default listener (SoundService.DefaultListenerLocation)
-- before falling back to creating our own.
local DEFAULT_LISTENER_TIMEOUT = 3

local function IsWiredToDevice(Listener: AudioListener): boolean
    for _, ExistingWire in Listener:GetConnectedWires("Output") do
        local Target = (ExistingWire :: Wire).TargetInstance
        if Target and Target:IsA("AudioDeviceOutput") then
            return true
        end
    end

    return false
end

-- Ensures the current camera has exactly one listener -> device output path.
-- The engine creates (and wires) a default listener on the camera when
-- SoundService.DefaultListenerLocation is Camera, and on live clients that can
-- happen before or after this runs, so wiring blindly produces a duplicate-connection error.
local function EnsureOutput(Camera: Camera)
    local Deadline = os.clock() + DEFAULT_LISTENER_TIMEOUT
    local Listener = Camera:FindFirstChildWhichIsA("AudioListener")

    while not Listener and os.clock() < Deadline and Camera.Parent do
        task.wait(0.1)
        Listener = Camera:FindFirstChildWhichIsA("AudioListener")
    end

    if not Camera.Parent or workspace.CurrentCamera ~= Camera then
        return
    end

    if not Listener then
        Listener = Instance.new("AudioListener")
        Listener.Parent = Camera
    end

    -- Give the engine a frame to connect its own wire before checking.
    task.wait()
    if IsWiredToDevice(Listener) then
        return
    end

    local OutputDevice = SoundService:FindFirstChildWhichIsA("AudioDeviceOutput")
    if not OutputDevice then
        OutputDevice = Instance.new("AudioDeviceOutput")
        OutputDevice.Parent = SoundService
    end

    local OutputWire = Instance.new("Wire")
    OutputWire.Name = "output_wire"
    OutputWire.SourceInstance = Listener
    OutputWire.TargetInstance = OutputDevice
    OutputWire.Parent = Camera
end

function CreateOutput()
    -- workspace.CurrentCamera (not workspace.Camera): the client's camera can be
    -- replaced after joining, which destroys anything parented to the old one.
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        local Camera = workspace.CurrentCamera
        if Camera then
            task.spawn(EnsureOutput, Camera)
        end
    end)

    if workspace.CurrentCamera then
        task.spawn(EnsureOutput, workspace.CurrentCamera)
    end
end

function Controller:Init()
    CreateOutput()

    local Audios = Instance.new("Folder")
    Audios.Name = "Sounds"
    Audios.Parent = workspace.World

    local Group = Instance.new("SoundGroup")
    Group.Name = "Master"
    Group.Parent = Audios

    for _, Category in AUDIO_CATEGORIES do
        local SubGroup = Instance.new("SoundGroup")
        SubGroup.Name = Category
        SubGroup.Parent = Group

        for _, Priority in AUDIO_PRIORITY do
            local Sound = Instance.new("SoundGroup")
            Sound.Name = Priority
            Sound.Parent = SubGroup
        end
    end
end

function Controller:GetGroup(Category: string, Priority: string?, Base: boolean?)
    local Master = workspace.World:FindFirstChild("Sounds"):FindFirstChild("Master")
    if not Master or not Master:FindFirstChild(Category) then
        return Master
    end

    if Base then
        return Master:FindFirstChild(Category)
    end

    return Master:FindFirstChild(Category):FindFirstChild(Priority or GameEnum.AudioPriorities.Medium)
end

function Controller:EditVolume(Category: string, Value: number)
    local Group = self:GetGroup(Category, nil, true)
    if not Group then
        return
    end

    Group.Volume = math.clamp(Value, 0, 2)

    for _, ObjInstance in Group:GetDescendants() do
        if not ObjInstance:IsA("Attachment") then
            continue
        end

        local Volume = ObjInstance:GetAttribute("TrackVolume")
        if typeof(Volume) ~= 'number' then
            continue
        end

        ObjInstance.AudioPlayer.Volume = Volume * Group.Volume
    end
end

return Controller