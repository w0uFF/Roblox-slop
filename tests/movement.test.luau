--!strict
local M = require("../src/shared/Framework/MovementMath")
local C = require("../src/shared/Framework/ReferenceProfile")
local n = 0
local function check(ok: boolean, name: string)
	assert(ok, name)
	n += 1
	print("PASS " .. name)
end
local function close(a: number, b: number): boolean return math.abs(a-b) < 1e-6 end

local x,z = M.step(12,0,0,0,true,true,1/144,C)
check(close(x,12) and close(z,0),"strict hop preserves momentum")
x,z = M.step(12,0,0,0,true,false,1/60,C)
check(x < 12 and z == 0,"ground friction")
x,z = M.step(12,0,1,0,false,false,1/60,C)
check(close(x,12),"no forward air acceleration beyond projected cap")
x,z = M.step(12,0,0,1,false,false,1/60,C)
check(M.speed(x,z) > 12 and z > 0,"air strafe gains speed")
local a,b = M.accelerate(0,0,1,1,8,2,0.5)
check(close(M.speed(a,b),8),"diagonal normalized")
a,b = M.step(50,0,0,0,false,false,0,C)
check(close(M.speed(a,b),C.maxSpeed),"speed safeguard")
check(M.padTiming(1,1,C.padWindow) == "boost","pad contact exact")
check(M.padTiming(1,1.013947,C.padWindow) == "boost","measured boost window")
check(M.padTiming(1,1.014,C.padWindow) == "boost","upper boundary")
check(M.padTiming(1,0.999,C.padWindow) == "early","early input")
check(M.padTiming(1,1.048,C.padWindow) == "late","failed input too late")
local function sprint(rate: number): number
	local x,z = 0,0
	for _=1,rate do x,z = M.step(x,z,1,0,true,false,1/rate,C) end
	return x
end
check(close(sprint(60),sprint(144)),"sprint response frame-rate invariant")
local x37,z37 = 0,0
for _=1,8 do x37,z37 = M.step(x37,z37,1,0,true,false,1/144,C) end
check(math.abs(x37-7.03)<0.2,"reference sprint onset at 56 ms")
check(close(C.gravity/C.studMetres * C.studMetres,C.gravity),"unit conversion")
check(C.boostPadSpeed > C.normalPadSpeed,"boost adds lift")
print(string.format("%d tests passed",n))
