// TODO: Impact effects
// TODO: Fix the shape! They have a cone like transparent trail in game

AddCSLuaFile()
DEFINE_BASECLASS "BaseProjectile"

scripted_ents.Register( ENT, "StroggPlasmaBolt" )

sound.Add {
	name = "StroggPlasmaBoltImpactCrack",
	channel = CHAN_STATIC,
	level = 70,
	pitch = { 140, 160 },
	volume = .5,
	sound = "npc/sniper/echo1.wav"
}

sound.Add {
	name = "StroggPlasmaBoltImpactHiss",
	channel = CHAN_STATIC,
	level = 60,
	pitch = { 140, 160 },
	volume = .5,
	sound = "npc/sniper/sniper1.wav"
}

local CEntity = FindMetaTable "Entity"
local CEntity_GetPos = CEntity.GetPos
local CEntity_GetForward = CEntity.GetForward

if CLIENT then
	local cOuterColor = Color( 255, 96, 0 )
	local cInnerColor = Color( 255, 96, 255 )
	local cTrailInnerColor = Color( 255, 64, 64 )
	local cTrailOuterColor = Color( 255, 200, 200 )

	local mMaterial = CreateMaterial( "StroggPlasmaBoltMain", "UnlitGeneric", {
		[ "$vertexcolor" ] = 1,
		[ "$vertexalpha" ] = 1,
		[ "$additive" ] = 1,
		[ "$basetexture" ] = "sprites/quake4/energy1"
	} )

	local render_SetMaterial = render.SetMaterial
	local render_DrawSprite = render.DrawSprite

	local CVector = FindMetaTable "Vector"
	local CVector_Set = CVector.Set
	local CVector_Negate = CVector.Negate
	local CVector_Mul = CVector.Mul
	local CVector_Add = CVector.Add

	local vTemp1, vTemp2 = Vector(), Vector()

	function ENT:Draw()
		render_SetMaterial( mMaterial )

		local vMe = CEntity_GetPos( self )
		local dBack = CEntity_GetForward( self )
		CVector_Negate( dBack )

		for i = 0, 1, .07 do
			CVector_Set( vTemp1, vMe )
			CVector_Set( vTemp2, dBack )
			CVector_Mul( vTemp2, ( 1 - i ) * 10 )
			CVector_Add( vTemp1, vTemp2 )

			render_DrawSprite( vTemp1, 12 * i ^ .5, 12 * i ^ .5, cOuterColor )
			for _ = 1, 2 do render_DrawSprite( vTemp1, 6 * i ^ .5, 6 * i ^ .5, cInnerColor ) end

			CVector_Set( vTemp1, vMe )
			CVector_Set( vTemp2, dBack )
			CVector_Mul( vTemp2, i * 10 )
			CVector_Add( vTemp1, vTemp2 )

			cTrailInnerColor.a = i ^ 3 * 24
			render_DrawSprite( vTemp1, 32 * i ^ ( 1 / 3 ), 32 * i ^ ( 1 / 3 ), cTrailInnerColor )

			cTrailOuterColor.a = i ^ 3 * 96
			render_DrawSprite( vTemp1, 16 * i ^ ( 1 / 3 ), 16 * i ^ ( 1 / 3 ), cTrailOuterColor )
		end
	end

	return
end

local SOLID_VPHYSICS = SOLID_VPHYSICS

local CEntity_GetTable = CEntity.GetTable
local CEntity_SetModel = CEntity.SetModel
local CEntity_PhysicsInit = CEntity.PhysicsInit
local CEntity_SetHealth = CEntity.SetHealth
local CEntity_SetMaxHealth = CEntity.SetMaxHealth

function ENT:Initialize()
	CEntity_SetModel( self, "models/weapons/w_missile_launch.mdl" )
	CEntity_PhysicsInit( self, SOLID_VPHYSICS )
	CEntity_SetHealth( self, 55 )
	CEntity_SetMaxHealth( self, 55 )
end

ENT.__PROJECTILE_IMPACT__ = true
ENT.IMPACT_flDamage = 55

ENT.__PROJECTILE_ROCKET__ = true
ENT.ROCKET_flSpeed = 5500

local CEntity_GetPhysicsObject = CEntity.GetPhysicsObject
local CEntity_NextThink = CEntity.NextThink
local CurTime = CurTime

function ENT:Think()
	local pPhys = CEntity_GetPhysicsObject( self )
	if !IsValid( pPhys ) then return end
	pPhys:SetVelocity( CEntity_GetForward( self ) * CEntity_GetTable( self ).ROCKET_flSpeed )
	CEntity_NextThink( self, CurTime() )
	return true
end

local util_BlastDamage = util.BlastDamage
local CEntity_GetOwner = CEntity.GetOwner
local IsValid = IsValid
local ParticleEffect = ParticleEffect

local CEntity_OBBCenter = CEntity.OBBCenter
local CEntity_EmitSound = CEntity.EmitSound
local CEntity_GetAngles = CEntity.GetAngles
local CEntity_EmitSound = CEntity.EmitSound
local CEntity_WaterLevel = CEntity.WaterLevel
local CEntity_Remove = CEntity.Remove
local util_Effect = util.Effect

function ENT:Detonate( MyTable, pEntity )
	MyTable = MyTable || CEntity_GetTable( self )
	if MyTable.bDetonated then return end

	local vPos = CEntity_GetPos( self )
	vPos:Add( CEntity_OBBCenter( self ) )

	local pOwner = CEntity_GetOwner( self )
	if !IsValid( pOwner ) then pOwner = self end

	self:EmitSound "StroggPlasmaBoltImpactCrack"
	self:EmitSound "StroggPlasmaBoltImpactHiss"

	if IsValid( pEntity ) then
		local pDamage = DamageInfo()
		pDamage:SetAttacker( pOwner )
		pDamage:SetDamage( self.IMPACT_flDamage )
		pDamage:SetDamageType( DMG_PLASMA )
		pDamage:SetDamagePosition( self:GetPos() )
		pEntity:TakeDamageInfo( pDamage )
	end

	MyTable.bDetonated = true

	CEntity_Remove( self )
end

function ENT:PhysicsCollide( tData )
	local MyTable = CEntity_GetTable( self )
	MyTable.Detonate( self, MyTable, tData.HitEntity )
end

local CEntity_Health = CEntity.Health

function ENT:OnTakeDamage( dDamage )
	local MyTable = CEntity_GetTable( self )
	if MyTable.bDead then return 0 end
	local f = CEntity_Health( self ) - dDamage:GetDamage()
	CEntity_SetHealth( self, f )
	if f <= 0 then MyTable.bDead = true MyTable.Detonate( self, MyTable ) return 0 end
end
