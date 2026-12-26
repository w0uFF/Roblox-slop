--!strict
-- Original implementation; constants drawn from user-provided telemetry,
-- not original game code. The unmeasured tuning values remain provisional.
return table.freeze({
	studMetres = 0.28,
	gravity = 17.2411,
	jumpSpeed = 8.33,
	normalPadSpeed = 24.3,
	boostPadSpeed = 32.8648,
	padWindow = 0.014,
	-- Ground response fit to the first recorded sprint onset.
	walkSpeed = 8.07,
	groundAcceleration = 37.0,
	-- Remaining tuning, not measured engine constants.
	groundFriction = 5.5,
	stopSpeed = 2.0,
	airWishSpeed = 2.2,
	airAcceleration = 6.2,
	maxSpeed = 24.0,
	jumpBuffer = 0.025,
})
