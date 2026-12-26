--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Profile = require(ReplicatedStorage.ClimbShared.Framework.ReferenceProfile)

local STUD = 1/Profile.studMetres
workspace.Gravity = Profile.gravity * STUD
local existing = workspace:FindFirstChild("MovementLab")
if existing then existing:Destroy() end
local lab = Instance.new("Folder")
lab.Name = "MovementLab"
lab.Parent = workspace

local slate = Color3.fromRGB(39,49,61)
local steel = Color3.fromRGB(69,91,110)
local teal = Color3.fromRGB(64,209,187)
local amber = Color3.fromRGB(255,176,77)
local function platform(name: string, position: Vector3, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size * STUD
	p.Position = position * STUD
	p.Color = color
	p.Material = material or Enum.Material.Metal
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = lab
	return p
end
local function label(part: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 54)
	gui.StudsOffset = Vector3.new(0, 5, 0)
	gui.MaxDistance = 150*STUD
	gui.AlwaysOnTop = false
	gui.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1,1)
	l.BackgroundColor3 = Color3.fromRGB(15,21,30)
	l.BackgroundTransparency = 0.12
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.fromRGB(229,234,242)
	l.TextSize = 21
	l.Text = text
	l.Parent = gui
end

local spawn = Instance.new("SpawnLocation")
spawn.Name = "LabSpawn"
spawn.Size = Vector3.new(7,0.6,7)*STUD
spawn.Position = Vector3.new(0,1,5)*STUD
spawn.Anchored = true
spawn.Neutral = true
spawn.Color = slate
spawn.Material = Enum.Material.Metal
spawn.Duration = 0
spawn.Parent = lab
label(spawn,"MOVEMENT LAB  /  01")

-- Runway with 5-metre visual intervals; no gaps or artificial boost forces.
platform("Runway",Vector3.new(0,0,-59),Vector3.new(10,1,128),slate)
for i=0,24 do
	local tick = platform("DistanceMark",Vector3.new(-4.4,0.53,-5*i),Vector3.new(0.25,0.055,0.12),teal,Enum.Material.Neon)
	tick.CanCollide = false
	tick.CanQuery = false
end

-- Original benchmark lane with progressively wider gaps and rising platforms.
platform("JumpApproach",Vector3.new(25,0,-7),Vector3.new(10,1,28),steel)
local edge = -21
for i,gap in ipairs({2,3.5,5,7,9,11}) do
	local depth = 8
	local center = edge-gap-depth/2
	local p = platform("Gap"..i,Vector3.new(25,i*0.15,center),Vector3.new(8,1,depth),steel)
	label(p,string.format("GAP %d  /  %.1f m",i,gap))
	edge = center-depth/2
end

-- Pad station: clear floor, dedicated landing tiers and a measured height scale.
platform("PadDeck",Vector3.new(-25,0,0),Vector3.new(18,1,25),slate)
local pad = platform("BouncePad",Vector3.new(-25,0.7,-5),Vector3.new(4,0.4,4),teal,Enum.Material.Neon)
pad:SetAttribute("MovementPad",true)
label(pad,"PAD  /  EARLY SCROLL")
platform("PadLandingNormal",Vector3.new(-20,12,-10),Vector3.new(6,0.6,6),steel)
platform("PadLandingBoost",Vector3.new(-31,24,-11),Vector3.new(6,0.6,6),amber)
for i=0,6 do
	local p = platform("PadHeightMark",Vector3.new(-35,5*i,-9),Vector3.new(0.4,0.15,1.5),amber,Enum.Material.Neon)
	p.CanCollide = false
	p.CanQuery = false
end

local stations = {
	Runway = Vector3.new(0,1.3,1),
	Gaps = Vector3.new(25,1.0,0),
	Pad = Vector3.new(-25,1.0,5),
}
for index,name in ipairs({"Runway","Gaps","Pad"}) do
	local p = platform("Selector"..name,Vector3.new((index-2)*2.1,1.4,7),Vector3.new(1.7,0.2,1.7),teal,Enum.Material.Metal)
	p.CanCollide = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Enter "..name
	prompt.ObjectText = "Test station"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.Parent = p
	prompt.Triggered:Connect(function(player)
		local char = player.Character
		local dest = stations[name]
		if char and dest then
			player:SetAttribute("LabStation",name)
			char:PivotTo(CFrame.new((dest+Vector3.new(0,2,0))*STUD))
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then root.AssemblyLinearVelocity = Vector3.zero end
		end
	end)
end
local reset = Instance.new("RemoteEvent")
reset.Name = "ResetLab"
reset.Parent = ReplicatedStorage.ClimbShared
local lastReset: {[Player]: number} = {}
local function resetPlayer(player: Player)
	local now = os.clock()
	if lastReset[player] and now-lastReset[player] < 0.35 then return end
	lastReset[player] = now
	local char = player.Character
	if not char then return end
	local station = player:GetAttribute("LabStation")
	local dest = typeof(station) == "string" and stations[station] or stations.Runway
	char:PivotTo(CFrame.new((dest+Vector3.new(0,2,0))*STUD))
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end
reset.OnServerEvent:Connect(resetPlayer)
RunService.Heartbeat:Connect(function()
	for _,player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local rootPart = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if rootPart and rootPart:IsA("BasePart") and rootPart.Position.Y < -20*STUD then
			resetPlayer(player)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player) lastReset[player] = nil end)
workspace.FallenPartsDestroyHeight = -60*STUD
Lighting.ClockTime = 17.5
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(80,89,109)
Lighting.OutdoorAmbient = Color3.fromRGB(97,109,128)
