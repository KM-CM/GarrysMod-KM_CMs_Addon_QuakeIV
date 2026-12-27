// TODO: Flinching
// TODO: Rework all of the subclasses to use FireWeapon

DEFINE_BASECLASS "BaseActor"

if !CLASS_STROGG then Add_NPC_Class "CLASS_STROGG" end
ENT.m_iDefaultClass = CLASS_STROGG

ENT.vHullMins = Vector( -13, -13 )
ENT.vHullMaxs = Vector( 13, 13, 72 )
ENT.vHullDuckMins = ENT.vHullMins
ENT.vHullDuckMaxs = ENT.vHullMaxs

ENT.bCannotCarryWeapons = true

ENT.flVisionYaw = 60
ENT.flVisionPitch = 45

ENT.m_sIdleSequence = "idle_alert"

ENT.m_sPitchPoseParameter = "body_pitch"
ENT.m_sYawPoseParameter = "body_yaw"

ENT.flJumpHeight = 64

ENT.m_sDefaultCombatSchedule = "PlantToShoot"

function ENT:OnCreateRagdoll( pRagdoll )
	pRagdoll:EmitSound "StroggMarineDeath"
	BaseClass.OnCreateRagdoll( self, pRagdoll )
end

function ENT:IsInPlantDelta( vTarget, MyTable )
	local aPose = ( vTarget - MyTable.GetShootPos( self ) ):Angle()
	local aBody = self:GetAngles()
	return math.abs( math.AngleDifference( aBody[ 1 ], aPose[ 1 ] ) ) <= 90 && math.abs( math.AngleDifference( aBody[ 2 ], aPose[ 2 ] ) ) <= 90
end

function ENT:IsInPewDelta( vTarget, MyTable )
	local aPose = ( vTarget - MyTable.GetShootPos( self ) ):Angle()
	local aBody = self:GetAngles()
	return math.abs( math.AngleDifference( aBody[ 1 ], aPose[ 1 ] ) ) <= 45 && math.abs( math.AngleDifference( aBody[ 2 ], aPose[ 2 ] ) ) <= 45
end

function ENT:RapidFireCode( MyTable )
	if MyTable.m_pFiringIsAllowed.StroggMarine then
		FireWeapon( self, "Weapon", MyTable.pActiveWeaponTemplates.Weapon )
	end
end

ENT.pActiveBodyTemplates = {
	Weapon = {
		SetAimTarget = function( self, vaAimTarget ) self.vaAimTargetPose = vaAimTarget end,
		GetAimTarget = function( self ) return self.vaAimTargetPose end
	}
}

ENT.m_flNextTaunt = 0

// YEAAAKUUUCHUUUUU
function ENT:AnnounceContact( MyTable )
	if CurTime() > MyTable.m_flNextTaunt then
		MyTable.PrioritySentence( self, { sSound = "StroggMarineTaunt" }, MyTable )
		MyTable:ResetGenericTauntTimer()
	end
end

function ENT:ResetGenericTauntTimer() self.m_flNextTaunt = CurTime() + math.random() * 12 end

function ENT:PlantThread( pSchedule, MyTable )
	local sPlant, sShoot, sUnplant

	if MyTable.bMachineGun then
		if math.random( 2 ) == 1 then
			sPlant, sShoot, sUnplant = "fire1_start", "fire1_loop", "fire1_end"
		else
			sPlant, sShoot, sUnplant = "fire3_start", "fire3_loop", "fire3_end"
		end
	else
		if math.random( 2 ) == 1 then
			sPlant, sShoot, sUnplant = "fire4_start", "fire4_loop", "fire4_end"
		else
			sPlant, sShoot, sUnplant = "fire3_start", "fire3_loop", "fire3_end"
		end
	end

	local bNow = math.random( 2 ) == 1

	if !pSchedule.bAimOnly && bNow && math.random( 2 ) == 1 && CurTime() > MyTable.m_flNextTaunt then
		MyTable.PrioritySentence( self, { sSound = "StroggMarineTaunt" }, MyTable )
		MyTable:ResetGenericTauntTimer()
	end

	local pWeapon = MyTable.pActiveWeaponTemplates.Weapon

	if !pWeapon.IsActive( self ) then pWeapon.Deploy( self ) end

	MyTable.AnimationSystemHalt( self, MyTable )
	MyTable.PlaySequenceAndWait( self, sPlant, math.Rand( .8, 1.2 ), true, function()
		MyTable.AnimationSystemHalt( self, MyTable )
		MyTable:ResetGenericTauntTimer()
	end )

	if !pSchedule.bAimOnly && !bNow && math.random( 2 ) == 1 && CurTime() > MyTable.m_flNextTaunt then
		MyTable.PrioritySentence( self, { sSound = "StroggMarineTaunt" }, MyTable )
	end

	while !pSchedule.bDone do
		pSchedule.bPlanted = true

		if pSchedule.bAimOnly then
			MyTable.PromoteSequenceInstant( self, sShoot, 0 )
			coroutine.yield()
			continue
		end

		// Maybe add firing ahead? In Quake IV, they don't, but it'd be somewhat(?) lore accurate.
		// Also, not sure if we actually want to check if the target is in our weapon cone.
		// I think lore accurate Strogg Marines would fire all over the place.
		local pEntity = pSchedule.pTarget
		if IsValid( pEntity ) then
			MyTable.vaAimTargetPose = pEntity:GetPos() + pEntity:OBBCenter()
		else
			MyTable.vaAimTargetPose = pSchedule.vTarget
		end

		MyTable.m_pFiringIsAllowed.StroggMarine = true

		MyTable.vaAimTargetBody = pSchedule.vTarget

		if MyTable.vaAimTargetPose then
			local aPose = ( MyTable.vaAimTargetPose - MyTable.GetShootPos( self ) ):Angle()
			aPose[ 1 ] = math.NormalizeAngle( aPose[ 1 ] )
			aPose[ 2 ] = math.NormalizeAngle( aPose[ 2 ] )
			MyTable.vaAimTargetPose = aPose
			local aBody = self:GetAngles()
			if math.abs( math.AngleDifference( aBody[ 1 ], aPose[ 1 ] ) ) >= 90 || math.abs( math.AngleDifference( aBody[ 2 ], aPose[ 2 ] ) ) >= 90 then
				pSchedule.sReturn = "DELTA"
				break
			end
		end

		MyTable.PlaySequenceAndWait( self, sShoot,
			( self:SequenceDuration( self:LookupSequence( sShoot ) ) / pWeapon.Delay() ), true, function()
			MyTable.AnimationSystemHalt( self, MyTable )
		end )
		coroutine.yield()
	end

	local pWeapon = MyTable.pActiveWeaponTemplates.Weapon
	if pWeapon.IsActive( self ) then pWeapon.Holster( self ) end

	MyTable.AnimationSystemHalt( self, MyTable )
	MyTable.PlaySequenceAndWait( self, sUnplant, math.Rand( .5, 1.5 ), nil, function()
		MyTable.AnimationSystemHalt( self, MyTable )
	end )
end

function ENT:Initialize()
	self:SetHealth( 160 )
	self:SetMaxHealth( 160 )
	self:SetCollisionBounds( self.vHullMins, self.vHullMaxs )
	// TODO: Vary masses depending on Strogg type?
	if self:PhysicsInitShadow( false, false ) then self:GetPhysicsObject():SetMass( 108 ) end
	self:SetBloodColor( BLOOD_COLOR_RED )
	BaseClass.Initialize( self )
end

ENT.flWalkSpeed = 110
ENT.flJogSpeed = 220 // Animation version is 196
ENT.flTopSpeed = 260 // Animation version is 242

function ENT:MoveAlongPath( pPath, flSpeed, _, tFilter )
	local pLocomotion = self.loco
	
	pLocomotion:SetJumpHeight( self.flJumpHeight )

	if self.WEAPON_STANCE == WEAPON_STANCE_PASSIVE then
		if !self:IsOnGround() then
		elseif flSpeed <= ( self.flWalkSpeed * 1.1 ) then
			self:DoRootMotion( "walk_all", flSpeed, nil, nil, nil, MOVEMANIP_FULL )
		else
			self:DoRootMotion( "run_all", flSpeed, nil, nil, nil, MOVEMANIP_FULL )
		end

		self:GroundMovement( pPath, tFilter )

		return
	end

	if !self:IsOnGround() then
	elseif flSpeed <= ( self.flWalkSpeed * 1.1 ) then
		self:DoRootMotion( "back_walk", flSpeed, nil, nil, nil, MOVEMANIP_FULL )
		self:DoRootMotion( "left_run", flSpeed, nil, nil, nil, MOVEMANIP_FORWARD )
		self:DoRootMotion( "right_run", flSpeed, nil, nil, nil, MOVEMANIP_FORWARD )
	else
		self:DoRootMotion( "back_run", flSpeed, nil, nil, nil, MOVEMANIP_FULL )
		self:DoRootMotion( "left_run", flSpeed, nil, nil, nil, MOVEMANIP_FORWARD )
		self:DoRootMotion( "right_run", flSpeed, nil, nil, nil, MOVEMANIP_FORWARD )
	end

	self:GroundMovement( pPath, tFilter )
end

function ENT:OnKilled( pDamage )
	if BaseClass.OnKilled( self, pDamage ) then return end
	self:BecomeRagdoll( pDamage )
end

ENT.Dodge = {
	DodgeLeft = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "dodge_left2" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "dodge_left2", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "dodge_left2", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	DodgeRight = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "dodge_right2" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "dodge_right2", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "dodge_right2", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	StepBack = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "step_back" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "step_back", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "step_back", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	SidestepLeft = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "sidestep_left" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "sidestep_left", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "sidestep_left", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	SidestepRight = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "sidestep_right" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "sidestep_right", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "sidestep_right", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	AttackPointLeft = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "attackpoint_left" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "attackpoint_left", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "attackpoint_left", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	AttackPointRight = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "attackpoint_right" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "attackpoint_right", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "attackpoint_right", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	},

	DiveRoll = {
		HasDodgePart = function() return true end,

		MinimumSpeed = function() return .8 end,
		MaximumSpeed = function() return 1.2 end,

		Duration = function( self ) return self:SequenceDuration( self:LookupSequence "dive_roll" ) end,

		Point = function( self, flCycle )
			local _, v = self:GetSequenceMovement( self:LookupSequence "dive_roll", 0, flCycle )
			v:Mul( self:GetModelScale() )
			v:Rotate( self:GetAngles() )
			v:Add( self:GetPos() )
			return v
		end,

		Perform = function( self, MyTable, flMultiplier )
			MyTable.AnimationSystemHalt( self, MyTable )
			MyTable.PlaySequenceAndMove( self, "dive_roll", flMultiplier, nil, function()
				local pEnemy = MyTable.Enemy
				if IsValid( pEnemy ) then MyTable.vaAimTargetPose = pEnemy:GetPos() + pEnemy:OBBCenter() end

				MyTable.Look( self, MyTable )
				MyTable.HandleTurning( self, MyTable )
			end )
		end
	}
}

ENT.SequenceEvents = {
	dodge_left2 = {
		[ .15 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .5 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	dodge_right2 = {
		[ .2 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .5 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	step_back = {
		[ .2 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .35 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .5 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	sidestep_left = {
		[ .2 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .6 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	sidestep_right = {
		[ .2 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .6 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	attackpoint_left = {
		[ .1 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .25 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	attackpoint_right = {
		[ .4 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .68 ] = function( self ) self:EmitSound "StroggMarineStep" end
	},

	dive_roll = {
		[ .16 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .41 ] = function( self ) self:EmitSound "StroggMarineStep" end,
		[ .7 ] = function( self ) self:EmitSound "StroggMarineStep" end,
	}
}
