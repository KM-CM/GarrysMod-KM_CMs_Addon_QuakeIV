AddCSLuaFile()
DEFINE_BASECLASS "StroggMarine"

list.Set( "NPC", "StroggMarineMachineGun", {
	Name = "#StroggMarineMachineGun",
	Class = "StroggMarineMachineGun",
	Category = "#Strogg"
} )

sound.Add {
	name = "StroggMarineMachineGunFire",
	channel = CHAN_WEAPON,
	level = 150,
	pitch = { 90, 110 },
	sound = { "Strogg/Marine/MachineGunShot1.wav", "Strogg/Marine/MachineGunShot2.wav" }
}

sound.Add {
	name = "StroggMarineMachineGunFireAuto",
	channel = CHAN_AUTO,
	level = 150,
	pitch = { 90, 110 },
	sound = { "Strogg/Marine/MachineGunShot1.wav", "Strogg/Marine/MachineGunShot2.wav" }
}

sound.Add {
	name = "StroggMarineReadyMachineGun",
	channel = CHAN_STATIC,
	level = 75,
	pitch = { 95, 105 },
	sound = "Strogg/Marine/ReadyMachineGun.wav"
}

function ENT:OverrideTracerOrigin() return self:GetShootPos() end
function ENT:GetMuzzleFlashPosition() return self:GetShootPos() + self:GetForward() * 24 end
function ENT:GetMuzzleFlashAngles() return self:GetAngles() end

function ENT:GetShootPos() return self:GetBonePosition( self:LookupBone "rElbo" ) end

if CLIENT then return end

ENT.bMachineGun = true

ENT.bPlantToShoot = true

ENT.m_flReadyTime = 0

ENT.pActiveWeaponTemplates = {
	Weapon = {
		SetFiringIsAllowed = function( self, bFiringIsAllowed ) self.m_pFiringIsAllowed.StroggMarine = bFiringIsAllowed end,

		Attachment = function() return "Weapon" end,

		Deploy = function( self )
			self:EmitSound "StroggMarineReadyMachineGun"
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

		SpreadX = function() return .007 end,
		SpreadY = function() return .007 end,

		Automatic = function() return true end,

		Delay = function() return 60 / 900 end,

		Sound = function() return "StroggMarineMachineGunFire" end,
		Sound = function() return "StroggMarineMachineGunFireAuto" end,

		Damage = function() return 30 end
	}
}

function ENT:Initialize()
	self:SetModel "models/meercat/quake4/strogg/stroggs/strogg_machinegun.mdl"
	self:SetSkin( math.random( self:SkinCount() ) - 1 )
	BaseClass.Initialize( self )
end

scripted_ents.Register( ENT, "StroggMarineMachineGun" )
