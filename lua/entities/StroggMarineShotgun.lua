AddCSLuaFile()
DEFINE_BASECLASS "StroggMarine"

list.Set( "NPC", "StroggMarineShotgun", {
	Name = "#StroggMarineShotgun",
	Class = "StroggMarineShotgun",
	Category = "#Strogg"
} )

sound.Add {
	name = "StroggMarineShotgunFire",
	channel = CHAN_WEAPON,
	level = 150,
	pitch = { 90, 110 },
	sound = "Strogg/Marine/ShotgunShot.wav"
}

sound.Add {
	name = "StroggMarineReadyShotgun",
	channel = CHAN_STATIC,
	level = 75,
	pitch = { 95, 105 },
	sound = "Strogg/Marine/ReadyShotgun.wav"
}

sound.Add {
	name = "StroggMarinePumpShotgun",
	channel = CHAN_STATIC,
	level = 110,
	pitch = { 95, 105 },
	sound = "Strogg/Marine/PumpShotgun.wav"
}

function ENT:OverrideTracerOrigin() return self:GetShootPos() end
function ENT:GetMuzzleFlashPosition() return self:GetShootPos() + self:GetForward() * 24 end
function ENT:GetMuzzleFlashAngles() return self:GetAngles() end

function ENT:GetShootPos() return self:GetBonePosition( self:LookupBone "rElbo" ) end

if CLIENT then return end

ENT.m_flReadyTime = 0

ENT.pActiveWeaponTemplates = {
	Weapon = {
		SetFiringIsAllowed = function( self, bFiringIsAllowed ) self.m_pFiringIsAllowed.StroggMarine = bFiringIsAllowed end,

		Attachment = function() return "Weapon" end,

		Deploy = function( self )
			self:EmitSound "StroggMarineReadyShotgun"
			self.m_flReadyTime = CurTime() + .2
			self.m_bWeapon = true
		end,

		Holster = function( self )
			self.m_flReadyTime = 0
			self.m_bWeapon = nil
		end,

		WillBeReadyBy = function( self ) return self.m_flReadyTime end,

		IsActive = function( self ) return self.m_bWeapon end,

		Condition = function( self ) return self.m_bWeapon && CurTime() > self.m_flReadyTime end,

		BarrelVector = function( self ) return self:GetShootPos() end,

		BarrelDirection = function( self ) return self:GetAimVector() end,

		SpreadX = function() return .03 end,
		SpreadY = function() return .03 end,

		Num = function() return 12 end,

		Automatic = function() end,

		Delay = function() return .7 end,

		Sound = function() return "StroggMarineShotgunFire" end,

		Damage = function() return 18 end,

		FireStandThread = function( self, MyTable )
			MyTable.AnimationSystemHalt( self, MyTable )

			MyTable.pActiveWeaponTemplates.Weapon.Deploy( self )

			local flMultiplier = 1 - .2 * math.random() * math.random()

			timer.Simple( .65 / flMultiplier, function()
				if IsValid( self ) then
					// TODOTODO: Check if no allies are in the way!
					MyTable.bNoPump = true
					FireWeapon( self, "Weapon", MyTable.pActiveWeaponTemplates.Weapon )
					MyTable.bNoPump = nil
				end
			end )

			timer.Simple( 1.15 / flMultiplier, function()
				if IsValid( self ) then
					self:EmitSound "StroggMarinePumpShotgun"
				end
			end )

			MyTable.PlaySequenceAndMove( self, "attack_shotgun_new", flMultiplier, true, function()
				MyTable.AnimationSystemHalt( self, MyTable )
			end )

			MyTable.pActiveWeaponTemplates.Weapon.Holster( self )
		end,

		FireCrouchThread = function( self, MyTable )
			MyTable.AnimationSystemHalt( self, MyTable )

			MyTable.pActiveWeaponTemplates.Weapon.Deploy( self )

			local flMultiplier = 1 - .2 * math.random() * math.random()

			timer.Simple( .42 / flMultiplier, function()
				if IsValid( self ) then
					// TODOTODO: Check if no allies are in the way!
					MyTable.bNoPump = true
					FireWeapon( self, "Weapon", MyTable.pActiveWeaponTemplates.Weapon )
					MyTable.bNoPump = nil
				end
			end )

			timer.Simple( .7 / flMultiplier, function()
				if IsValid( self ) then
					self:EmitSound "StroggMarinePumpShotgun"
				end
			end )

			MyTable.PlaySequenceAndMove( self, "crouch_shotgun", flMultiplier, true, function()
				MyTable.AnimationSystemHalt( self, MyTable )
			end )

			MyTable.pActiveWeaponTemplates.Weapon.Holster( self )
		end,

		Effects = function( self )
			if self.bNoPump then return end

			timer.Simple( .4, function()
				if IsValid( self ) then
					self:EmitSound "StroggMarinePumpShotgun"
				end
			end )
		end
	}
}

function ENT:Initialize()
	self:SetModel "models/meercat/quake4/strogg/stroggs/strogg_ye_shtgn.mdl"
	self:SetSkin( math.random( self:SkinCount() ) - 1 )
	BaseClass.Initialize( self )
end

scripted_ents.Register( ENT, "StroggMarineShotgun" )
