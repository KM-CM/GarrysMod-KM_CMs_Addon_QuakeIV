// TODO: Lights
// TODO: Drive FX... duh
// TODO: Recharging armor and health sound
// TODO: More HUD, probably?

AddCSLuaFile()
DEFINE_BASECLASS "BaseVehicle"

list.Set( "Vehicles", "SpaceMarineCorpsHovertank", {
	Name = "#SpaceMarineCorpsHovertank",
	Class = "SpaceMarineCorpsHovertank",
	Category = "#SpaceMarineCorps",
	Information = "We all know exactly what this does",
	Model = ""
} )

scripted_ents.Register( ENT, "SpaceMarineCorpsHovertank" )

sound.Add {
	name = "SpaceMarineCorpsHovertankSingleModeLeverLower",
	channel = CHAN_STATIC,
	level = 50,
	pitch = { 90, 110 },
	sound = "buttons/lever7.wav"
}

sound.Add {
	name = "SpaceMarineCorpsHovertankSingleModeLeverLift",
	channel = CHAN_STATIC,
	level = 50,
	pitch = { 120, 130 },
	sound = "doors/door_metal_thin_close2.wav"
}

sound.Add {
	name = "SpaceMarineCorpsHovertankEngineLoop",
	channel = CHAN_AUTO,
	level = 120, // Actually 105 dB, using 120 for Source Engine, because... Source Engine.
	sound = "SpaceMarineCorps/Hovertank/EngineLoop.wav"
}

sound.Add {
	name = "SpaceMarineCorpsHovertank105mmShot",
	channel = CHAN_AUTO,
	level = 150,
	pitch = { 90, 110 },
	sound = {
		"Stroggos/Shootplosion1.wav",
		"Stroggos/Shootplosion2.wav",
		"Stroggos/Shootplosion3.wav",
		"Stroggos/Shootplosion4.wav"
	}
}

sound.Add {
	name = "SpaceMarineCorpsHovertank105mmDetonate",
	channel = CHAN_AUTO,
	level = 150,
	pitch = { 80, 120 },
	sound = {
		"SpaceMarineCorps/Explosion1.wav",
		"SpaceMarineCorps/Explosion2.wav",
		"SpaceMarineCorps/Explosion3.wav"
	}
}

sound.Add {
	name = "SpaceMarineCorpsHovertank105mmReload",
	channel = CHAN_STATIC,
	level = 85,
	sound = "SpaceMarineCorps/Hovertank/CannonReload.wav"
}

local MACHINEGUN_BONE = "machinegun_barrel_ExtraBone"
local CANNON_BONE = "barrel_ExtraBone"

function ENT:GetMuzzleFlashPosition( sMuzzleFlash )
	if sMuzzleFlash == "SpaceMarineCorpsHovertank105mmMuzzleFlash" then
		local vPos = self:GetBonePosition( self:LookupBone( CANNON_BONE ) )
		return vPos
	end

	local vPos = self:GetBonePosition( self:LookupBone( MACHINEGUN_BONE ) )
	return vPos
end

ENT.vHullMins = Vector( -169.009094, -105.097206, -.089951 )
ENT.vHullMaxs = Vector( 163.811111, 104.995407, 123.655037 )

function ENT:Initialize()
	local vMins, vMaxs = self.vHullMins, self.vHullMaxs

	self:SetModel "models/SpaceMarineCorps/Hovertank.mdl"

	if SERVER then
		self.aTurretAngles = Angle()
		self.vTurretVelocity = Vector()

		// Normally, a cannon without vaAimTargetPose doesn't rotate
		// This way, if you sit into the driver's seat of a hovertank
		// that didn't have a gunner (or another driver in single mode),
		// you can tell that it's a new one by the fact that the cannon
		// will not turn (normally it'll turn in the last direction).
		// This is a small fix to make the gameplay "more emergent", I guess ;)
		// And... I also guess it's... "realistic"?
		self.vaAimTargetPose = self:GetAngles()
		self.vaAimTargetBody = self:GetAngles()

		self:SetHealth( 16384 )
		self:SetMaxHealth( 16384 )

		self:PhysicsInitConvex( {
			Vector( vMins[ 1 ], vMins[ 2 ], vMins[ 3 ] ),
			Vector( vMins[ 1 ], vMins[ 2 ], vMaxs[ 3 ] ),
			Vector( vMins[ 1 ], vMaxs[ 2 ], vMins[ 3 ] ),
			Vector( vMins[ 1 ], vMaxs[ 2 ], vMaxs[ 3 ] ),
			Vector( vMaxs[ 1 ], vMins[ 2 ], vMins[ 3 ] ),
			Vector( vMaxs[ 1 ], vMins[ 2 ], vMaxs[ 3 ] ),
			Vector( vMaxs[ 1 ], vMaxs[ 2 ], vMins[ 3 ] ),
			Vector( vMaxs[ 1 ], vMaxs[ 2 ], vMaxs[ 3 ] )
		} )

		self:SetMoveType( MOVETYPE_VPHYSICS )

		local pPhys = self:GetPhysicsObject()
		if IsValid( pPhys ) then
			pPhys:SetMaterial "solidmetal"
			pPhys:SetMass( 40000 )
			pPhys:Wake()
		end
	end

	BaseClass.Initialize( self )

	self:SetSolid( SOLID_VPHYSICS )
	self:EnableCustomCollisions( true )
	self:SetCollisionBounds( vMins, vMaxs )
end

function ENT:TestCollision( startpos, delta, isbox, extents, mask )
	// Let normal SOLID_VPHYSICS handle player hull traces so walking works, ahem, "normally"
	if isbox then return true end

	local hitPos, hitNormal, fraction = util.IntersectRayWithOBB(
		startpos,
		delta,
		self:GetPos(),
		self:GetAngles(),
		self.vHullMins,
		self.vHullMaxs
	)

	if !hitPos then return end

	return {
		HitPos = hitPos,
		Normal = hitNormal,
		Fraction = fraction
	}
end

if CLIENT then
	local IPS_TO_KMH = .09144

	ENT.SPEEDOMETER_flNextPoll = 0
	ENT.SPEEDOMETER_flDisplayed = 0

	local function SpeedometerThink( pVehicle )
		local flTime = CurTime()

		// Real speedometers poll at ~15 Hz instead of every single render frame
		if flTime >= pVehicle.SPEEDOMETER_flNextPoll then
			pVehicle.SPEEDOMETER_flNextPoll = flTime + .065

			local flTrueSpeed, flMeasured = pVehicle:GetVelocity():Length() * IPS_TO_KMH

			if pVehicle:GetNW2Bool "btrGround" then
				// Subtle sensor noise and slight positive calibration bias
				// Did you know real speedos legally read ~2-3% high? ;)
				flMeasured = flTrueSpeed * 1.025 + math.Rand( -.3, .3 )
			else
				// Fall back to noisy inertial estimate
				flMeasured = flTrueSpeed * math.Rand( .88, 1.08 )
			end

			if flTrueSpeed < 2 then flMeasured = 0 end

			// Sensor inertia and damping
			pVehicle.SPEEDOMETER_flDisplayed = Lerp( .35, pVehicle.SPEEDOMETER_flDisplayed, flMeasured )
		end

		return math.Round( pVehicle.SPEEDOMETER_flDisplayed )
	end

	local TAN_MACHINEGUN_REAL, TAN_CANNON_REAL = .0024 * 2, .002 * 2
	local TAN_MACHINEGUN, TAN_CANNON = TAN_MACHINEGUN_REAL * 5, TAN_CANNON_REAL * 5

	local TEXID_MACHINEGUN = surface.GetTextureID "quake4hud/crosshair_smg"
	local TEXID_CANNON = surface.GetTextureID "quake4hud/crosshair_lightninggun"

	local mScope = CreateMaterial( "SpaceMarineCorpsHovertankScope", "UnlitGeneric", {
		[ "$basetexture" ] = "models/weapons/quake4/machinegun/smgscope",
		[ "$translucent" ] = 1,
		[ "$vertexalpha" ] = 1,
		[ "$vertexcolor" ] = 1,
		[ "$ignorez" ] = 1
	} )

	sound.Add {
		name = "SpaceMarineCorpsHovertankZoomIn",
		channel = CHAN_STATIC,
		sound = "weapons/quake4/machinegun/zoom_in.ogg"
	}

	sound.Add {
		name = "SpaceMarineCorpsHovertankZoomOut",
		channel = CHAN_STATIC,
		sound = "weapons/quake4/machinegun/zoom_out.ogg"
	}

	// TODO: Add a "we are leaving this vehicle" hook and reset this when it triggers
	local l_flZoom, l_flLastZoom, l_flLastCalcView = 0, 0, 0

	local function DrawAim( self, pPlayer, bHandleScope )
		local function fFilter( pEntity )
			if pEntity == self || pEntity == pPlayer || GetOwner( pEntity ) == self then return false end
			return true
		end

		local vPos, aAngle = self:GetBonePosition( self:LookupBone( MACHINEGUN_BONE ) )
		local vHit = util.TraceLine( {
			start = vPos,
			endpos = vPos + aAngle:Forward() * 999999,
			filter = fFilter
		} ).HitPos
		local pToScreenMachineGun = vHit:ToScreen()
		surface.SetDrawColor( 255, 255, 255, 200 )
		surface.SetTexture( TEXID_MACHINEGUN )
		local flSize = Tangent2Pixel( Lerp( l_flZoom, TAN_MACHINEGUN, TAN_MACHINEGUN_REAL ), vPos, vHit ) * 1.25
		surface.DrawTexturedRect( pToScreenMachineGun.x - flSize, pToScreenMachineGun.y - flSize, flSize * 2, flSize * 2 )

		local vPos, aAngle = self:GetBonePosition( self:LookupBone( CANNON_BONE ) )
		local vHit = util.TraceLine( {
			start = vPos,
			endpos = vPos - aAngle:Right() * 999999,
			filter = fFilter
		} ).HitPos
		local pToScreenCannon = vHit:ToScreen()
		surface.SetDrawColor( 255, 255, 255, 200 )
		surface.SetTexture( TEXID_CANNON )
		local flSize = Tangent2Pixel( Lerp( l_flZoom, TAN_CANNON, TAN_CANNON_REAL ), vPos, vHit ) * 1.25
		surface.DrawTexturedRect( pToScreenCannon.x - flSize, pToScreenCannon.y - flSize, flSize * 2, flSize * 2 )

		if bHandleScope then
			if l_flZoom > .2 && l_flLastZoom < .2 then
				self:EmitSound "SpaceMarineCorpsHovertankZoomIn"
			elseif l_flZoom <= .8 && l_flLastZoom > .8 then
				self:EmitSound "SpaceMarineCorpsHovertankZoomOut"
			end

			l_flLastZoom = l_flZoom

			local flX, flY
			if self:GetNW2Bool "bMainMachineGun" then
				flX, flY = pToScreenMachineGun.x, pToScreenMachineGun.y
			else
				flX, flY = pToScreenCannon.x, pToScreenCannon.y
			end

			local iW, iH = ScrW(), ScrH()
			local flMult = math.max( math.max( flX, iW - flX ) * 2 / iW, math.max( flY, iH - flY ) * 2 / iH )
			local flDrawW = iW * flMult
			local flDrawH = iH * flMult

			surface.SetDrawColor( 255, 255, 255, l_flZoom ^ 2 * 255 )
			surface.SetMaterial( mScope )
			surface.DrawTexturedRect( flX - flDrawW * .5, flY - flDrawH * .5, flDrawW, flDrawH )
		end
	end

	VEHICLE_HOOKS.spacemarinecorpshovertank = {
		SeatBetween = {
			CalcView = function( pVehicle, pView )
				l_flZoom = 0

				pView.origin = pVehicle:GetPos() + pVehicle:GetUp() * 64
			end
		},

		// TODO: Dual mode view
		Driver = {
			HUDPaint = function( pVehicle, pPlayer )
				DrawAim( pVehicle, pPlayer, !pVehicle:GetNW2Bool "bDualMode" )

				local iSpeedKMH = SpeedometerThink( pVehicle )
				local flX, flY = ScrW() * .08, ScrH() * .86

				draw.SimpleText( string.format( "%03d", iSpeedKMH ), "SpaceMarineCorpsReadoutLarge", flX, flY, Color( 180, 245, 255, 230 ), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
				draw.SimpleText( "KM/H", "SpaceMarineCorpsLabel", flX + 6, flY + 2, Color( 140, 210, 225, 190 ), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			end,

			CalcView = function( pVehicle, pView, pPlayer )
				if pVehicle:GetNW2Bool "bDualMode" then
					l_flZoom = 0
					l_flLastZoom = 0
					l_flLastCalcView = SysTime()

					local iBone = pVehicle:LookupBone "forward_armor"
					local vPos, aAngles = pVehicle:GetBonePosition( iBone )

					pView.origin = vPos - aAngles:Up() * 24 - aAngles:Right() * 32
					pView.znear = 1 + 1 / 3
					pView.fov = 95
					pView.flShakeMultiplier = .08

					return
				end

				VEHICLE_HOOKS.spacemarinecorpshovertank.Gunner.CalcView( pVehicle, pView, pPlayer )
			end
		},

		Gunner = {
			HUDPaint = function( self, pPlayer )
				DrawAim( self, pPlayer, true )
			end,

			CalcView = function( pVehicle, pView, pPlayer )
				if pPlayer:KeyDown( IN_ZOOM ) then
					l_flZoom = math.min( 1, l_flZoom + TimeScale() * ( SysTime() - l_flLastCalcView ) * ( 1 - l_flZoom ) * 10 )
				else
					l_flZoom = math.max( 0, l_flZoom - TimeScale() * ( SysTime() - l_flLastCalcView ) * l_flZoom * 10 )
				end

				l_flLastCalcView = SysTime()

				local vPos, aAngles = pVehicle:GetBonePosition( pVehicle:LookupBone "barrel" )
				pView.origin = vPos - aAngles:Forward() * 12 - aAngles:Right() * 2 + aAngles:Up() * 8
				pView.angles = ( -aAngles:Right() ):Angle()
				pView.angles[ 3 ] = pView.angles[ 3 ] + aAngles[ 1 ]
				pView.znear = 5
				pView.fov = Lerp( l_flZoom, 70, 15 )
				pView.flShakeMultiplier = .05
			end
		}
	}

	return
end

ENT.bDualMode = true

local COMMANDS = {
	dual = {
		Name = function( self ) return self.bDualMode && "GenericEnableSingleMode" || "GenericEnableDualMode" end,

		Perform = function( self, pPlayer )
			if self.bDualMode then
				self.bDualMode = nil
				self:EmitSound "SpaceMarineCorpsHovertankSingleModeLeverLower"
				pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericSingleModeIsEnabled")]]
				return
			end

			self.bDualMode = true
			self:EmitSound "SpaceMarineCorpsHovertankSingleModeLeverLift"
			pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericDualModeIsEnabled")]]
		end
	},

	// TODO: Switch sounds
	power = {
		Name = function( self ) return self.bPowered && "GenericMainPowerDisable" || "GenericMainPowerEnable" end,

		Perform = function( self, pPlayer )
			if self.bPowered then
				self.bPowered = nil
				pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericMainPowerIsDisabled")]]
				return
			end

			self.bPowered = true
			pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericMainPowerIsEnabled")]]
		end,
	},

	// TODO: Switch sounds
	engine = {
		Name = function( self ) return self.bEngine && "GenericEngineDisable" || "GenericEngineEnable" end,

		Perform = function( self, pPlayer )
			if self.bEngine then
				self.bEngine = nil
				pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericEngineIsDisabled")]]
				return
			end

			if !self.bPowered then
				pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericEngineRequiresMainPowerToEnable")]]
				return
			end

			self.bEngine = true
			pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericEngineIsEnabled")]]
		end
	}
}

function ENT:WhineSoundContext()
	self.SOUND_CONTEXT_pContext = { Cicada = true }
	self.SOUND_bSmoothEntry = true
end

// "STOP PLAYING WITH MY BITCH! I-I MEAN PITCH!!"
//  - Kahsune Tetoh
ENT.m_flLastUpdatePitch = 0
function ENT:UpdateEnginePitch( flFrac )
	// TODO: When engine starts/stops, the pitch should smoothly climb up/down
	local flFrameTime = CurTime() - self.m_flLastUpdatePitch
	self.m_flLastUpdatePitch = CurTime()

	local pEngineLoop = self.m_pEngineLoop
	if !pEngineLoop then
		pEngineLoop = CreateSound( self, "SpaceMarineCorpsHovertankEngineLoop" )
		self:WhineSoundContext()
		pEngineLoop:PlayEx( 0, 0 )
		self.m_pEngineLoop = pEngineLoop
	end

	if flFrac then
		self:WhineSoundContext()
		pEngineLoop:ChangeVolume( math.Clamp( 2 / 3 + 1 / 3 * flFrac ^ .5, 2 / 3, 1 ) )

		self:WhineSoundContext()
		pEngineLoop:ChangePitch( math.Clamp( 50 + 65 * flFrac ^ .5, 50, 115 ) )
	else
		self:WhineSoundContext()
		pEngineLoop:ChangeVolume( 0 )

		self:WhineSoundContext()
		pEngineLoop:ChangePitch( 0 )
	end
end

function ENT:OnRemove()
	local pEngineLoop = self.m_pEngineLoop
	if pEngineLoop then pEngineLoop:Stop() end
	BaseClass.OnRemove( self )
end

local HATCH = { exit = { vExit = Vector( -27, 0, 200 ) } }
HATCH.hatch = HATCH.exit

ENT.flLastMove = 0

ENT.pSeats = {
	Driver = {
		vSeat = Vector( -26, 24, 48 ),
		pExits = HATCH,
		sName = "GenericDriverSeat",
		pBinds = { "mid", "gunner" },
		pCommands = COMMANDS,
		PassengerIsVisible = function() end,

		PlayerControls = function( self, pPlayer, pCommand )
			local flFrameTime = math.min( .1, CurTime() - self.flLastMove )
			self.flLastMove = CurTime()

			local aCurrentAngles = self:GetAngles()

			local aLastAngles = self.m_aLastAngles || aCurrentAngles
			self.m_aLastAngles = aCurrentAngles

			local aEye = pPlayer:EyeAngles()
			if !self.bDualMode then self.vaAimTargetPose = Angle( aEye ) end
			self.vaAimTargetBody = Angle( aEye )

			local aShit = Angle( aEye )
			aShit[ 1 ] = aShit[ 1 ] - math.AngleDifference( aCurrentAngles[ 1 ], aLastAngles[ 1 ] )
			aShit[ 2 ] = aShit[ 2 ] - math.AngleDifference( aCurrentAngles[ 2 ], aLastAngles[ 2 ] )
			pPlayer:SetEyeAngles( self:WorldToLocalAngles( aShit ) )

			local aMe = self:GetAngles()

			aEye[ 1 ] = aMe[ 1 ]
			aEye[ 3 ] = aMe[ 3 ]

			if self.bEngine then
				local pPhys = self:GetPhysicsObject()
				local vTarget, flFrac = CalculateSimpleAccelerationAndDecelerationSetPlanar(
					self:GetForward(), self:GetRight(), self:GetUp(),
					pPhys:GetVelocity(),
					( aEye:Forward() * pCommand:GetForwardMove() + aEye:Right() * pCommand:GetSideMove() ):GetNormalized() * self.flTopSpeed,
					self.flTopSpeed, self.flAcceleration, self.flDeceleration,
					flFrameTime
				)
				self:UpdateEnginePitch( flFrac )
				pPhys:SetVelocity( vTarget )
			end

			if !self.bDualMode then
				local pPhys = self:GetPhysicsObject()

				if pCommand:GetMouseWheel() != 0 then
					// TODO: Swap sound
					self.bMainMachineGun = !self.bMainMachineGun
				end

				if pCommand:KeyDown( self.bMainMachineGun && IN_ATTACK2 || IN_ATTACK ) then
					FireWeapon( self, "Cannon", self.pActiveWeaponTemplates.Cannon )
				end
	
				if pCommand:KeyDown( self.bMainMachineGun && IN_ATTACK || IN_ATTACK2 ) then
					FireWeapon( self, "MachineGun", self.pActiveWeaponTemplates.MachineGun )
				end

				return
			end
		end
	},

	SeatBetween = {
		vSeat = Vector( -33, 24, 51 ),
		pExits = HATCH,
		sName = "GenericSeatBetween",
		pBinds = { "gunner", "driver" },
		PassengerIsVisible = function() end,
		pCommands = COMMANDS
	},

	Gunner = {
		vSeat = Vector( -40, 24, 54 ),
		pExits = HATCH,
		sName = "GenericGunnerSeat",
		pBinds = { "mid", "driver" },
		pCommands = COMMANDS,
		PassengerIsVisible = function() end,
		PlayerControls = function( self, pPlayer, pCommand )
			if !self.bDualMode then return end

			self.vaAimTargetPose = pPlayer:EyeAngles()

			if pCommand:GetMouseWheel() != 0 then
				// TODO: Swap sound
				self.bMainMachineGun = !self.bMainMachineGun
			end

			if pCommand:KeyDown( self.bMainMachineGun && IN_ATTACK2 || IN_ATTACK ) then
				FireWeapon( self, "Cannon", self.pActiveWeaponTemplates.Cannon )
			end

			if pCommand:KeyDown( self.bMainMachineGun && IN_ATTACK || IN_ATTACK2 ) then
				FireWeapon( self, "MachineGun", self.pActiveWeaponTemplates.MachineGun )
			end
		end
	}
}

ENT.pSeatBinds = {
	driver = "Driver",
	mid = "SeatBetween",
	gunner = "Gunner"
}

function ENT:AdditionalView( pPlayer )
	pPlayer:SendLua [[chat.AddText()]]

	if self.bDualMode then
		pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericDualModeIsEnabled")]]
	else
		pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericSingleModeIsEnabled")]]
	end

	if self.bPowered then
		pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericMainPowerIsEnabled")]]
	else
		pPlayer:SendLua [[chat.AddText(Color(32,32,255),language.GetPhrase"GenericMainPowerIsDisabled")]]
	end
end

function ENT:SelectEnterSeat()
	local pSeats = self.pSeats
	if !IsValid( pSeats.SeatBetween.pUser ) then return "SeatBetween" end
	if !IsValid( pSeats.Driver.pUser ) then return "Driver" end
	if !IsValid( pSeats.Gunner.pUser ) then return "Gunner" end
end

function ENT:AllowPassengerDamage() end

ENT.flShieldLimit = 2048
ENT.flShieldMin = -500 // Capacitor overload
ENT.flShield = ENT.flShieldLimit
ENT.flShieldRechargeArrestor = 0
ENT.flShieldRechargeSpeed = 256

ENT.flRepairArrestor = 0
ENT.flRepairSpeed = 512

ENT.flArrestDuration = 5

ENT.flTopSpeed = 2000
ENT.flAcceleration = 1000
ENT.flDeceleration = 1400

function ENT:OnTakeDamage( pDamage )
	local flRaw = pDamage:GetDamage()

	if flRaw <= 0 then return end

	local flHullRaw = 0

	if !self.bPowered then
		flHullRaw = flRaw
	elseif self.flShield > 0 then
		local flScale = math.Clamp( ( 200 / flRaw ) ^ .5, .35, 1 )
		local flShieldDamage = flRaw * flScale

		if self.flShield >= flShieldDamage then
			// Active grid absorbs 100% of the damage
			self.flShield = self.flShield - flShieldDamage
			self.flShieldRechargeArrestor = math.max( self.flShieldRechargeArrestor, CurTime() + math.min( flShieldDamage ^ .25, self.flArrestDuration ) * .1 )
		else
			// Shield shatters on this hit
			self.flRepairArrestor = CurTime() + self.flArrestDuration
			self.flShieldRechargeArrestor = CurTime() + self.flArrestDuration
			local flUnabsorbedRatio = 1 - ( self.flShield / flShieldDamage )
			flHullRaw = flRaw * flUnabsorbedRatio
			self.flShield = math.max( self.flShieldMin, self.flShield - flShieldDamage )
		end
	else
		self.flRepairArrestor = CurTime() + self.flArrestDuration
		self.flShieldRechargeArrestor = CurTime() + self.flArrestDuration
		flHullRaw = flRaw
	end

	if flHullRaw > 0 then
		local flHullDamage = flHullRaw * math.Clamp( flHullRaw / 800, 0, 1 )
		self:SetHealth( self:Health() - flHullDamage )
	end

	if self:Health() <= 0 then
		// TODO: Blow up
		self:Remove()
	end
end

ENT.flNextArmorLevelsCriticalWarning = 0

ENT.flShieldKlaxon = 0

ENT.flTurretStiffness = 55
ENT.flTurretDamping = 24

local TURRET_DATA = {
	sBone = "cannon_base",
	sBoneYaw = "turret",
	sAngles = "aTurretAngles",
	sTarget = "vaAimTargetPose",
	sVelocity = "vTurretVelocity",
	sStiffness = "flTurretStiffness",
	sDamping = "flTurretDamping",
	vOffset = Vector(),
	flPitchClampDown = 10,
	flPitchClampUp = 50,
	PitchAxis = 2,
	YawAxis = 2,
	Rotation = function( aAngles ) return aAngles end
}

local HOVER_HEIGHT = 24
local HOVER_SPRING = 80
local HOVER_DAMPING = 6

local vBoxMins = Vector( -80, -80, -.089951 )
local vBoxMaxs = Vector( 80, 80, 0 )

ENT.flTurnSpeed = 90
ENT.flTurnAcceleration = 180
ENT.flTurnDeceleration = 240

function ENT:Think()
	self:SetNW2Bool( "bDualMode", self.bDualMode )
	self:SetNW2Bool( "bMainMachineGun", self.bMainMachineGun )

	if !self.bPowered then
		self:SetNW2Bool "btrGround"

		self:UpdateEnginePitch()

		self.bEngine = nil
		self.bShieldsWereCritical = nil

		if self:Health() <= self:GetMaxHealth() * .7 then
			self:SetSkin( 2 )
		else
			self:SetSkin( 0 )
		end

		return BaseClass.Think( self )
	end

	if self.bEngine then
		if !IsValid( self.pSeats.Driver.pUser ) then self:UpdateEnginePitch( 0 ) end

		local vPos = self:GetPos() + self:GetUp() * self:OBBMins()[ 3 ]
		local pPhys = self:GetPhysicsObject()

		local trGround = util.TraceHull {
			start = vPos,
			endpos = vPos - Vector( 0, 0, HOVER_HEIGHT * 2.2 ),
			mask = bit.bor( MASK_SOLID, MASK_WATER ),
			mins = vBoxMins,
			maxs = vBoxMaxs,
			filter = function( pEntity ) return pEntity != self && !self.pUserToSeat[ pEntity ] end
		}

		self:SetNW2Bool( "btrGround", trGround.Hit )

		if trGround.Hit then
			local vVelocity = pPhys:GetVelocity()
			local flGravityZ = -physenv.GetGravity()[ 3 ]

			local flCurrentHeight = trGround.Fraction * ( HOVER_HEIGHT * 2.2 )
			local flHeightError = HOVER_HEIGHT - flCurrentHeight

			local flAddZ = ( flGravityZ + ( flHeightError * HOVER_SPRING ) - ( vVelocity[ 3 ] * HOVER_DAMPING ) ) * FrameTime()
			pPhys:AddVelocity( Vector( 0, 0, flAddZ ) )
		end

		local aAimTargetBody = self.vaAimTargetBody
		if isvector( aAimTargetBody ) then aAimTargetBody = ( aAimTargetBody - self:GetPos() ):Angle() end
		if !aAimTargetBody then aAimTargetBody = self:GetAngles() end

		local vDesiredUp = trGround.Hit && trGround.HitNormal || Vector( 0, 0, 1 )
		local vDesiredForward = Angle( 0, aAimTargetBody[ 2 ], 0 ):Forward()
		local vDesiredRight = vDesiredForward:Cross( vDesiredUp ):GetNormalized()
		vDesiredForward = vDesiredUp:Cross( vDesiredRight ):GetNormalized()

		local aGroundAligned = vDesiredForward:AngleEx( vDesiredUp )

		pPhys:SetAngleVelocity( CalculateAngularAccelerationAndDecelerationSet(
			self:GetAngles(),
			aGroundAligned,
			pPhys:GetAngleVelocity(),
			self.flTurnSpeed, self.flTurnAcceleration, self.flTurnDeceleration,
			FrameTime()
		) )
	else self:UpdateEnginePitch() end

	RotateBone( self, FrameTime(), TURRET_DATA, self:GetTable() )

	if self:Health() <= self:GetMaxHealth() * .7 then
		self:SetSkin( 3 )
	else
		self:SetSkin( 1 )
	end

	if CurTime() > self.flRepairArrestor then
		// TODO: Repair sound loop
		self:SetHealth( math.Approach( self:Health(), self:GetMaxHealth(), self.flRepairSpeed * FrameTime() ) )
	end

	if CurTime() > self.flShieldRechargeArrestor then
		// TODO: Recharge sound loop
		self.flShield = math.Approach( self.flShield, self.flShieldLimit, self.flShieldRechargeSpeed * FrameTime() )
	end

	if self.bShieldsWereCritical then
		if self.flShield > self.flShieldLimit / 3 then self.bShieldsWereCritical = nil end
	else
		if self.flShield <= self.flShieldLimit / 3 then
			if CurTime() > self.flNextArmorLevelsCriticalWarning then
				self.flNextArmorLevelsCriticalWarning = CurTime() + 3
				self:EmitSound "SpaceMarineCorpsCortanaArmorLevelsCritical"
			end

			self.bShieldsWereCritical = true
		end
	end

	local flKlaxonStart = self.flShieldLimit * 2 / 3
	if self.flShield <= flKlaxonStart then
		if self.flShieldKlaxon <= 0 then
			self:EmitSound "SpaceMarineCorpsShieldKlaxon"
			self.flShieldKlaxon = 1
		end

		self.flShieldKlaxon = self.flShieldKlaxon - FrameTime() / ( .27 + ( math.Clamp( self.flShield / flKlaxonStart, 0, 1 ) ^ 2.5 ) * ( 2 - .27 ) )
	else self.flShieldKlaxon = 0 end

	return BaseClass.Think( self )
end

local ScreenShake = util.ScreenShake

ENT.pActiveWeaponTemplates = {
	Cannon = {
		Condition = function( self ) return self.bPowered end,
		Attachment = function() return "Turret" end,

		BarrelVector = function( self )
			local vPos = self:GetBonePosition( self:LookupBone( CANNON_BONE ) )
			return vPos
		end,

		BarrelDirection = function( self )
			local _, aAngle = self:GetBonePosition( self:LookupBone( CANNON_BONE ) )
			return -aAngle:Right()
		end,

		SpreadX = function() return .002 end,
		SpreadY = function() return .002 end,

		Automatic = function() end,

		Delay = function() return 1 + 2 / 3 end,

		Sound = function() return "SpaceMarineCorpsHovertank105mmShot" end,

		MuzzleFlash = function() return "SpaceMarineCorpsHovertank105mmMuzzleFlash" end,

		Projectile = function() return "SpaceMarineCorpsHovertank105mmShell" end,

		Effects = function( self, vShoot )
			ScreenShake( vShoot, 80, 220, .26, 4800, true )
			timer.Simple( 1 / 3, function() if IsValid( self ) then self:EmitSound "SpaceMarineCorpsHovertank105mmReload" end end )
		end,

		// TODO: Cannon reverb
		//	ReverbRoomScale = function() return 800 ^ 3 end,
		//	
		//	ReverbAtmosphereInside = function() return "WeaponAtmosphereAssaultRifleInside" end,
		//	ReverbAtmosphereOutside = function() return "WeaponAtmosphereAssaultRifleOutside" end,
		//	
		//	ReverbReflectionInside = function() return "WeaponReflectionAssaultRifleInside" end,
		//	ReverbReflectionOutside = function() return "WeaponReflectionAssaultRifleOutside" end,
		//	
		//	ReverbReflectionInsideVolume = function() return	.35 end,
		//	ReverbReflectionOutsideVolume = function() return	.35 end,
		//	ReverbAtmosphereInsideVolume = function() return	.35 end,
		//	ReverbAtmosphereOutsideVolume = function() return	.35 end
	},

	MachineGun = {
		Condition = function( self ) return self.bPowered end,
		Attachment = function() return "Turret" end,

		BarrelVector = function( self )
			local vPos = self:GetBonePosition( self:LookupBone( MACHINEGUN_BONE ) )
			return vPos
		end,

		BarrelDirection = function( self )
			local _, aAngle = self:GetBonePosition( self:LookupBone( MACHINEGUN_BONE ) )
			return aAngle:Forward()
		end,

		SpreadX = function() return .0024 end,
		SpreadY = function() return .0024 end,

		Automatic = function() return true end,

		Delay = function() return 60 / 668 end,

		Sound = function() return "SpaceMarineCorpsMachineGunFire" end,

		Damage = function() return 105 end
	}
}

ENT.pActiveBodyTemplates = {
	Turret = {
		SetAimTarget = function( self, vaAimTarget ) self.vaAimTargetPose = vaAimTarget end,
		GetAimTarget = function( self ) return self.vaAimTargetPose end
	}
}
