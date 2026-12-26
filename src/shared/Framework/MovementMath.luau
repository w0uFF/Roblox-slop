--!strict
-- Engine-independent horizontal movement. Units: metres, seconds.
local MovementMath = {}

export type Config = {
	read walkSpeed: number,
	read groundAcceleration: number,
	read groundFriction: number,
	read stopSpeed: number,
	read airWishSpeed: number,
	read airAcceleration: number,
	read maxSpeed: number,
}

function MovementMath.speed(x: number, z: number): number
	return math.sqrt(x*x + z*z)
end

function MovementMath.accelerate(vx: number, vz: number, wx: number, wz: number, wish: number, acceleration: number, dt: number): (number, number)
	local w = MovementMath.speed(wx, wz)
	if w < 1e-8 then return vx, vz end
	wx, wz = wx / w, wz / w
	local add = wish - (vx*wx + vz*wz)
	if add <= 0 then return vx, vz end
	local gain = math.min(add, acceleration * wish * dt)
	return vx + wx*gain, vz + wz*gain
end

function MovementMath.friction(vx: number, vz: number, friction: number, stop: number, dt: number): (number, number)
	local speed = MovementMath.speed(vx, vz)
	if speed < 1e-8 then return 0, 0 end
	local nextSpeed = math.max(0, speed - math.max(stop, speed)*friction*dt)
	return vx*nextSpeed/speed, vz*nextSpeed/speed
end

function MovementMath.step(vx: number, vz: number, wx: number, wz: number, grounded: boolean, jumping: boolean, dt: number, config: Config): (number, number)
	dt = math.clamp(dt, 0, 0.05)
	if grounded and not jumping then
		local wishLength = MovementMath.speed(wx, wz)
		if wishLength < 1e-8 then
			vx, vz = MovementMath.friction(vx, vz, config.groundFriction, config.stopSpeed, dt)
		else
			-- A first-order response fitted from the reference sprint onset.
			-- Exact exponential discretization is stable across frame rates.
			local alpha = 1 - math.exp(-config.groundAcceleration * dt)
			vx += (wx/wishLength * config.walkSpeed - vx)*alpha
			vz += (wz/wishLength * config.walkSpeed - vz)*alpha
		end
	else
		-- An immediately accepted hop skips ground friction. Air acceleration is
		-- limited along the chosen direction, rather than resetting total speed.
		vx, vz = MovementMath.accelerate(vx, vz, wx, wz, config.airWishSpeed, config.airAcceleration, dt)
	end
	local s = MovementMath.speed(vx, vz)
	if s > config.maxSpeed then
		vx, vz = vx*config.maxSpeed/s, vz*config.maxSpeed/s
	end
	return vx, vz
end

function MovementMath.padTiming(contact: number, input: number, window: number): string
	local delta = input - contact
	if delta < -1e-9 then return "early" end
	if delta > window + 1e-9 then return "late" end
	return "boost"
end

return MovementMath
