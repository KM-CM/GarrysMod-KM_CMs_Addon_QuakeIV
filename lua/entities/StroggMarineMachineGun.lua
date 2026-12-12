AddCSLuaFile()
DEFINE_BASECLASS "StroggMarine"

list.Set( "NPC", "StroggMarineMachineGun", {
	Name = "#StroggMarineMachineGun",
	Class = "StroggMarineMachineGun",
	Category = "#Strogg"
} )

sound.Add {
	name = "StroggMarineMachineGunFire",
	channel = CHAN_STATIC,
	level = 150,
	pitch = { 95, 105 },
	sound = "^Strogg/Marine/MachineGunFire.wav"
}

function ENT:OverrideTracerOrigin() return self:GetShootPos() end
function ENT:GetMuzzleFlashPosition() return self:GetShootPos() + self:GetForward() * 24 end
function ENT:GetMuzzleFlashAngles() return self:GetAngles() end

function ENT:GetShootPos() return self:GetBonePosition( self:LookupBone "rElbo" ) end

if CLIENT then return end

ENT.bPlantToShoot = true

ENT.Primary_flDelay = 60 / 800
ENT.Primary_flSpreadX = .05
ENT.Primary_flSpreadY = .05
ENT.Primary_flDamage = 30

function ENT:PlantedFireWeapon( MyTable )
	self:EmitSound "StroggMarineMachineGunFire"

	local vShoot = MyTable.GetShootPos( self )
	local dShoot = MyTable.GetAimVector( self )

	local pEffectData = EffectData()

	pEffectData:SetEntity( self )
	pEffectData:SetMaterialIndex( 0 )

	pEffectData:SetOrigin( vShoot )
	pEffectData:SetStart( vShoot )
	pEffectData:SetNormal( dShoot )
	pEffectData:SetAngles( dShoot:Angle() )
	pEffectData:SetMagnitude( 1 / ( MyTable.Primary_flDelay * math.Rand( .75, 1.25 ) ) )

	util.Effect( "MuzzleFlashGeneric", pEffectData )

	self:FireBullets {
		Attacker = self,
		Src = vShoot,
		Dir = dShoot,
		Spread = Vector( MyTable.Primary_flSpreadX, MyTable.Primary_flSpreadY ),
		Damage = MyTable.Primary_flDamage,
		Force = 1
	}
end

local SKINS = { 0, 1, 2, 4, 5, 6, 7, 8 }

local NUM_SKINS = #SKINS

function ENT:Initialize()
	self:SetModel "models/meercat/quake4/strogg/stroggs/strogg_machinegun.mdl"
	self.m_iSkin = SKINS[ math.random( NUM_SKINS ) ]
	self:SetSkin( self.m_iSkin )
	BaseClass.Initialize( self )
end

scripted_ents.Register( ENT, "StroggMarineMachineGun" )
