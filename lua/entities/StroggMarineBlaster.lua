// TODO: Muzzleflashes!

AddCSLuaFile()
DEFINE_BASECLASS "StroggMarine"

list.Set( "NPC", "StroggMarineBlaster", {
	Name = "#StroggMarineBlaster",
	Class = "StroggMarineBlaster",
	Category = "#Strogg"
} )

sound.Add {
	name = "StroggMarineBlasterFire",
	channel = CHAN_WEAPON,
	level = 150,
	pitch = { 90, 110 },
	sound = {
		"Strogg/Marine/BlasterShot1.wav",
		"Strogg/Marine/BlasterShot2.wav"
	}
}

sound.Add {
	name = "StroggMarineBlasterFireAuto",
	channel = CHAN_AUTO,
	level = 150,
	pitch = { 90, 110 },
	sound = {
		"Strogg/Marine/BlasterShot1.wav",
		"Strogg/Marine/BlasterShot2.wav"
	}
}

sound.Add {
	name = "StroggMarineReadyBlaster",
	channel = CHAN_STATIC,
	level = 75,
	pitch = { 95, 105 },
	sound = "Strogg/Marine/ReadyBlaster.wav"
}

function ENT:OverrideTracerOrigin() return self:GetShootPos() end
function ENT:GetMuzzleFlashPosition() return self:GetShootPos() + self:GetForward() * 24 end
function ENT:GetMuzzleFlashAngles() return self:GetAngles() end

function ENT:GetShootPos() return self:GetBonePosition( self:LookupBone "muzzle" ) end

if CLIENT then return end

ENT.bPlantToShoot = true

local l_pLightColor = { 255, 154, 154, 1024 }

ENT.m_flReadyTime = 0

ENT.pActiveWeaponTemplates = {
	Weapon = {
		SetFiringIsAllowed = function( self, bFiringIsAllowed ) self.m_pFiringIsAllowed.StroggMarine = bFiringIsAllowed end,

		Attachment = function() return "Weapon" end,

		Deploy = function( self )
			self:EmitSound "StroggMarineReadyBlaster"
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

		SpreadX = function() return .006 end,
		SpreadY = function() return .006 end,

		Automatic = function() return true end,

		Delay = function() return 60 / 425 end,

		Sound = function() return "StroggMarineBlasterFire" end,
		Sound = function() return "StroggMarineBlasterFireAuto" end,

		Projectile = function() return "StroggPlasmaBolt" end,

		MuzzleFlash = function() return "StroggPlasmaMuzzleFlash" end,

		LightColor = function() return l_pLightColor end
	}
}

function ENT:Initialize()
	self:SetModel "models/meercat/quake4/strogg/stroggs/strogg_bl_blstr.mdl"
	self:SetSkin( math.random( self:SkinCount() ) - 1 )
	BaseClass.Initialize( self )
end

scripted_ents.Register( ENT, "StroggMarineBlaster" )
