--!strict
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local shared = ReplicatedStorage:WaitForChild("ClimbShared")
local Math = require(shared.Framework.MovementMath)
local P = require(shared.Framework.ReferenceProfile)
local bindings: {[string]: Enum.KeyCode} = table.clone(require(shared.Bindings))
local player = Players.LocalPlayer
local STUD = 1/P.studMetres
local reset = shared:WaitForChild("ResetLab") :: RemoteEvent

-- Keep Roblox's camera and collision solver; replace the movement inputs.
local playerModule = require(player.PlayerScripts:WaitForChild("PlayerModule"))
playerModule:GetControls():Disable()

local character: Model? = nil
local humanoid: Humanoid? = nil
local root: BasePart? = nil
local held: {[Enum.KeyCode]: boolean} = {}
local inputTimes: {number} = {}
local padContact: number? = nil
local padArmed = true
local padBoosted = false
local lastPadText = "No contact yet"
local lastPadMs: number? = nil
local lastJump = -1e9
local lastGrounded = false
local jumpCount = 0
local maxSpeed = 0
local status = "Loading"
local rebindAction: string? = nil
local wheelEnabled = true
local cameraLocked = true
local yaw = 0
local pitch = -0.18
local cameraDistance = 5.2 * STUD
local cameraSensitivity = 0.0026
local telemetry = table.create(7200)
local sampleIndex = 0
local sampleCount = 0
local exportBusy = false
local sessionStart = os.clock()
local maxSamples = 7200

local gui = Instance.new("ScreenGui")
gui.Name = "MovementLabHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(310, 282)
panel.Position = UDim2.fromOffset(16, 16)
panel.BackgroundColor3 = Color3.fromRGB(15,21,30)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0,10)
corner.Parent = panel
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(48,74,89)
stroke.Thickness = 1
stroke.Parent = panel
local function textLabel(name: string, y: number, height: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Position = UDim2.fromOffset(14,y)
	l.Size = UDim2.new(1,-28,0,height)
	l.BackgroundTransparency = 1
	l.TextColor3 = color
	l.TextSize = size
	l.Font = Enum.Font.GothamMedium
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Parent = panel
	return l
end
local heading = textLabel("Heading",12,20,13,Color3.fromRGB(64,209,187))
heading.Text = "MOVEMENT LAB   /   PROTOTYPE 0.1"
local speedLabel = textLabel("Speed",36,42,30,Color3.fromRGB(238,245,249))
local details = textLabel("Details",85,61,15,Color3.fromRGB(184,198,211))
local padLabel = textLabel("PadTiming",153,34,14,Color3.fromRGB(255,176,77))
local hint = textLabel("Hint",190,48,13,Color3.fromRGB(184,198,211))
hint.Text = "E: station at spawn  |  R: reset\nSettings: press a control to rebind"
local function button(name: string, label: string, x: number, y: number, w: number, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = label
	b.Position = UDim2.fromOffset(x,y)
	b.Size = UDim2.fromOffset(w,32)
	b.BackgroundColor3 = Color3.fromRGB(36,52,66)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 13
	b.TextColor3 = Color3.fromRGB(238,245,249)
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0,6)
	c.Parent = b
	return b
end
local menu = Instance.new("Frame")
menu.Size = UDim2.fromOffset(310,185)
menu.Position = UDim2.fromOffset(16,306)
menu.BackgroundColor3 = panel.BackgroundColor3
menu.Visible = false
menu.Parent = gui
local menuCorner = Instance.new("UICorner")
menuCorner.CornerRadius = UDim.new(0,10)
menuCorner.Parent = menu
local toggle = button("Settings","Controls",10,242,94,panel)
local resetBtn = button("Reset","Reset",108,242,94,panel)
local csvBtn = button("CSV","CSV log",206,242,94,panel)
toggle.Activated:Connect(function() menu.Visible = not menu.Visible end)
resetBtn.Activated:Connect(function() reset:FireServer() end)
local bindButtons: {[string]: TextButton} = {}
for i,action in ipairs({"forward","back","left","right","jump","reset"}) do
	local x = ((i-1)%2)*150+8
	local y = math.floor((i-1)/2)*38+10
	local b = button(action,action..": "..bindings[action].Name,x,y,142,menu)
	bindButtons[action] = b
	b.Activated:Connect(function()
		rebindAction = action
		b.Text = "Press a key..."
		table.clear(held)
	end)
end
local wheel = button("Wheel","Wheel jump: ON",8,126,292,menu)
wheel.Activated:Connect(function()
	wheelEnabled = not wheelEnabled
	wheel.Text = "Wheel jump: "..(if wheelEnabled then "ON" else "OFF")
end)
csvBtn.Activated:Connect(function()
	if exportBusy then return end
	exportBusy = true
	csvBtn.Text = "Exporting..."
	local snapshot = table.create(sampleCount)
	local start = (sampleIndex - sampleCount)%maxSamples
	for i=1,sampleCount do
		snapshot[i] = telemetry[(start+i-1)%maxSamples+1]
	end
	task.spawn(function()
		local id = tostring(math.floor(os.clock()*1000000))
		print("MLABCSV_BEGIN,"..id)
		print("MLABCSV_HEADER,t,x_m,y_m,z_m,vx_mps,vy_mps,vz_mps,grounded,pad_delta_ms,wish_x,wish_z,dt_s,status,jump_count")
		for i,item in ipairs(snapshot) do
			print("MLABCSV_ROW,"..item)
			if i%100 == 0 then task.wait() end
		end
		print("MLABCSV_END,"..id)
		csvBtn.Text = "CSV logged!"
		exportBusy = false
		task.delay(3,function() if not exportBusy then csvBtn.Text = "CSV log" end end)
	end)
end)

local function queueJump()
	table.insert(inputTimes, os.clock())
	if #inputTimes > 32 then table.remove(inputTimes,1) end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if rebindAction and input.UserInputType == Enum.UserInputType.Keyboard then
		local key = input.KeyCode
		if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Tab then
			bindButtons[rebindAction].Text = rebindAction..": "..bindings[rebindAction].Name
			rebindAction = nil
			return
		end
		local action = rebindAction
		for other,old in pairs(bindings) do
			if other ~= action and old == key then
				bindings[other] = bindings[action]
				bindButtons[other].Text = other..": "..bindings[other].Name
			end
		end
		bindings[action] = key
		bindButtons[action].Text = action..": "..key.Name
		rebindAction = nil
		return
	end
	if processed or not cameraLocked or UserInputService:GetFocusedTextBox() then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		held[input.KeyCode] = true
		if input.KeyCode == bindings.jump then queueJump() end
		if input.KeyCode == bindings.reset then reset:FireServer() end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard then held[input.KeyCode] = nil end
end)
ContextActionService:BindActionAtPriority("LabScrollJump",function(_, state, input)
	if not wheelEnabled or not cameraLocked or rebindAction then return Enum.ContextActionResult.Pass end
	if (state == Enum.UserInputState.Change or state == Enum.UserInputState.Begin) and input.Position.Z ~= 0 then
		queueJump()
	end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+100,Enum.UserInputType.MouseWheel)
ContextActionService:BindActionAtPriority("LabToggleCursor",function(_,state)
	if state == Enum.UserInputState.Begin then
		cameraLocked = not cameraLocked
		UserInputService.MouseBehavior = if cameraLocked then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = not cameraLocked
		table.clear(held)
		table.clear(inputTimes)
	end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+100,Enum.KeyCode.Tab)
UserInputService.WindowFocusReleased:Connect(function()
	table.clear(held)
	table.clear(inputTimes)
end)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
local function attach(c: Model)
	local h = c:WaitForChild("Humanoid") :: Humanoid
	local r = c:WaitForChild("HumanoidRootPart") :: BasePart
	if c ~= player.Character then return end
	character, humanoid, root = c,h,r
	h.WalkSpeed = 0
	h.UseJumpPower = true
	h.JumpPower = 0
	h.JumpHeight = 0
	h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
	for _,obj in ipairs(c:GetDescendants()) do
		if obj:IsA("BasePart") then
			local props = obj.CurrentPhysicalProperties
			obj.CustomPhysicalProperties = PhysicalProperties.new(props.Density,0,0,100,100)
		end
	end
	rayParams.FilterDescendantsInstances = {c}
	table.clear(held)
	table.clear(inputTimes)
	padContact = nil
	padArmed = true
	padBoosted = false
	lastJump = -1e9
	lastGrounded = false
	jumpCount = 0
	maxSpeed = 0
end
player.CharacterAdded:Connect(attach)
if player.Character then task.spawn(attach,player.Character) end

-- Mouse-look camera: movement remains camera-relative without holding RMB.
-- Tab unlocks the cursor for settings.
RunService:BindToRenderStep("LabOrbitCamera",Enum.RenderPriority.Camera.Value+1,function()
	local r,c = root,workspace.CurrentCamera
	if not r or not r.Parent or not c then return end
	c.CameraType = Enum.CameraType.Scriptable
	if cameraLocked and not UserInputService:GetFocusedTextBox() then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		local delta = UserInputService:GetMouseDelta()
		yaw -= delta.X*cameraSensitivity
		pitch = math.clamp(pitch-delta.Y*cameraSensitivity,-1.2,0.8)
	end
	local focus = r.Position+Vector3.new(0,0.5*STUD,0)
	local look = CFrame.fromOrientation(pitch,yaw,0).LookVector
	local offset = -look*cameraDistance
	local cameraHit = workspace:Raycast(focus,offset,rayParams)
	local position = if cameraHit then cameraHit.Position+look*0.25 else focus+offset
	c.CFrame = CFrame.lookAt(position,focus)
	c.Focus = CFrame.new(focus)
end)
local function wishDirection(): Vector3
	local camera = workspace.CurrentCamera
	if not camera then return Vector3.zero end
	local f = camera.CFrame.LookVector
	f = Vector3.new(f.X,0,f.Z)
	if f.Magnitude < 0.001 then return Vector3.zero end
	f = f.Unit
	local right = Vector3.new(-f.Z,0,f.X)
	local x = (if held[bindings.right] then 1 else 0)-(if held[bindings.left] then 1 else 0)
	local z = (if held[bindings.forward] then 1 else 0)-(if held[bindings.back] then 1 else 0)
	local v = f*z+right*x
	return if v.Magnitude > 0 then v.Unit else Vector3.zero
end

RunService.PreSimulation:Connect(function(dt)
	local r,h,c = root,humanoid,character
	if not r or not h or not c or r.Parent ~= c or h.Health <= 0 then return end
	if h:GetState() == Enum.HumanoidStateType.Dead then return end
	local now = os.clock()
	local v = r.AssemblyLinearVelocity * P.studMetres
	local foot = r.Size.Y/2 + h.HipHeight + (if h.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
	local hit = workspace:Raycast(r.Position,Vector3.new(0,-(foot+0.38),0),rayParams)
	local groundPart = if hit then hit.Instance else nil
	local grounded = hit ~= nil and hit.Normal.Y >= 0.7 and v.Y <= 0.8 and now-lastJump>0.065
	local onPad = grounded and groundPart ~= nil and groundPart:GetAttribute("MovementPad") == true
	local vy = v.Y
	local jumping = false
	local wish = wishDirection()
	if onPad and padArmed then
		padArmed = false
		padContact = now
		padBoosted = false
		lastPadText = "CONTACT / awaiting jump"
		lastPadMs = nil
		vy = P.normalPadSpeed
		jumping = true
		lastJump = now
		h:ChangeState(Enum.HumanoidStateType.Freefall)
	elseif not onPad and (padContact == nil or now-padContact>0.15) then
		padArmed = true
	end
	local contact = padContact
	if contact and not padBoosted then
		for _,stamp in ipairs(inputTimes) do
			local delta = stamp-contact
			if delta >= -0.035 then
				local result = Math.padTiming(contact,stamp,P.padWindow)
				lastPadMs = delta*1000
				lastPadText = string.upper(result)
				if result == "boost" then
					-- Apply the difference between the two launch velocities;
					-- elapsed gravity is already present in the regular bounce.
					vy += P.boostPadSpeed-P.normalPadSpeed
					padBoosted = true
					jumping = true
					jumpCount += 1
					break
				end
			end
		end
	end
	if contact and now-contact>0.15 then
		if lastPadMs == nil then lastPadText = "NORMAL BOUNCE / no jump" end
		padContact = nil
		contact = nil
	end
	if grounded and not onPad and not jumping then
		for _,stamp in ipairs(inputTimes) do
			if now-stamp <= P.jumpBuffer then
				vy = P.jumpSpeed
				lastJump = now
				jumpCount += 1
				jumping = true
				h:ChangeState(Enum.HumanoidStateType.Freefall)
				break
			end
		end
	end
	-- Consume each input pulse once; keep short-lived pre-landing buffer.
	for i=#inputTimes,1,-1 do
		if jumping or now-inputTimes[i] > P.jumpBuffer or (contact and inputTimes[i] >= contact-0.035) then
			table.remove(inputTimes,i)
		end
	end
	local vx,vz = Math.step(v.X,v.Z,wish.X,wish.Z,grounded,jumping,dt,P)
	h:Move(wish,false)
	r.AssemblyLinearVelocity = Vector3.new(vx,vy,vz)*STUD
	lastGrounded = grounded and not jumping
	status = if onPad then "PAD" elseif jumping then "JUMP" elseif grounded then "GROUND" else "AIR"
	maxSpeed = math.max(maxSpeed,Math.speed(vx,vz))
	-- Ring buffer, 120 s at 60 fps / 50 s at 144 fps; logs remain local.
	sampleIndex = sampleIndex%maxSamples+1
	sampleCount = math.min(maxSamples,sampleCount+1)
	local pos = r.Position*P.studMetres
	telemetry[sampleIndex] = string.format("%.5f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%s,%.4f,%.4f,%.6f,%s,%d",
		now-sessionStart,pos.X,pos.Y,pos.Z,vx,vy,vz,if lastGrounded then 1 else 0,if lastPadMs then string.format("%.2f",lastPadMs) else "",wish.X,wish.Z,dt,status,jumpCount)
end)
local hudElapsed = 0
RunService.RenderStepped:Connect(function(dt)
	hudElapsed += dt
	if hudElapsed < 0.05 then return end
	hudElapsed = 0
	local r = root
	if not r or not r.Parent then return end
	local v = r.AssemblyLinearVelocity * P.studMetres
	speedLabel.Text = string.format("%05.2f m/s",Math.speed(v.X,v.Z))
	details.Text = string.format("%s  •  Peak %.2f m/s\nHeight %.2f m  •  VY %+.2f\nJumps %d",status,maxSpeed,r.Position.Y*P.studMetres,v.Y,jumpCount)
	padLabel.Text = lastPadText .. (if lastPadMs then string.format(" (%+.2f ms)",lastPadMs) else "")
	hint.Text = "E: station  |  "..bindings.reset.Name..": reset  |  Tab: cursor\nJump: "..bindings.jump.Name..(if wheelEnabled then " / mouse wheel" else "")
end)
