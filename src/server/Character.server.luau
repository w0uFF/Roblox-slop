--!strict
-- The benchmark owns the physics of the entire avatar assembly. The native
-- humanoid controller must not apply locomotion forces to it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Profile = require(ReplicatedStorage.ClimbShared.Framework.ReferenceProfile)
local STUD = 1/Profile.studMetres

local function configure(player: Player, character: Model)
	local h = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	if character ~= player.Character then return end
	h.EvaluateStateMachine = false
	h.AutoRotate = false
	h.WalkSpeed = 0
	h.JumpPower = 0
	h.BreakJointsOnDeath = false
	-- Preserve appearance/rig. Use one stable, frictionless physical hull;
	-- limbs and accessories cannot drag, snag, or provide locomotion friction.
	local function disableVisualCollision(obj: Instance)
		if obj:IsA("BasePart") and obj.Name ~= "LabCollider" then
			obj.CanCollide = false
			if obj ~= root then obj.Massless = true end
		end
	end
	for _,obj in ipairs(character:GetDescendants()) do disableVisualCollision(obj) end
	character.DescendantAdded:Connect(disableVisualCollision)
	local foot = root.Size.Y/2+h.HipHeight+(if h.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
	local height = 1.65*STUD
	local collider = Instance.new("Part")
	collider.Name = "LabCollider"
	collider.Size = Vector3.new(0.72*STUD,height,0.72*STUD)
	collider.CFrame = root.CFrame*CFrame.new(0,height/2-foot,0)
	collider.Transparency = 1
	collider.Massless = true
	collider.CanCollide = true
	collider.CanTouch = true
	collider.CanQuery = true
	collider.CustomPhysicalProperties = PhysicalProperties.new(1,0,0,100,100)
	collider.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = collider
	weld.Parent = collider

	local anchor = Instance.new("Attachment")
	anchor.Name = "LabUprightAttachment"
	anchor.Parent = root
	local upright = Instance.new("AlignOrientation")
	upright.Name = "LabUpright"
	upright.Mode = Enum.OrientationAlignmentMode.OneAttachment
	upright.Attachment0 = anchor
	upright.CFrame = CFrame.fromOrientation(0,0,0)
	upright.RigidityEnabled = true
	upright.Parent = root
	local floorOffset = root.Position.Y-(collider.Position.Y-collider.Size.Y/2)
	root:SetAttribute("LabFootOffset",floorOffset)
	local success, msg = pcall(function() root:SetNetworkOwner(player) end)
	if not success then warn("MovementLab: network owner assignment failed",msg) end
	character:SetAttribute("LabControllerReady",true)
	print("MovementLab: isolated controller ready",player.Name)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character) configure(player,character) end)
	if player.Character then task.spawn(configure,player,player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _,player in ipairs(Players:GetPlayers()) do onPlayer(player) end
