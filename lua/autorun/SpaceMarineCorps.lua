sound.Add {
	name = "SpaceMarineCorpsCortanaArmorLevelsCritical",
	channel = CHAN_STATIC,
	level = 80,
	sound = "SpaceMarineCorps/Cortana/ArmorLevelsCritical.wav"
}

sound.Add {
	name = "SpaceMarineCorpsMachineGunFire",
	channel = CHAN_WEAPON,
	level = 150,
	sound = { "SpaceMarineCorps/MachineGun1.wav", "SpaceMarineCorps/MachineGun2.wav", "SpaceMarineCorps/MachineGun3.wav" }
}

sound.Add {
	name = "SpaceMarineCorpsShieldKlaxon",
	channel = CHAN_STATIC,
	level = 85,
	sound = "SpaceMarineCorps/ShieldKlaxon.wav"
}

sound.Add {
	name = "SpaceMarineCorpsWarningKlaxon",
	channel = CHAN_STATIC,
	level = 95,
	sound = "SpaceMarineCorps/WarningKlaxon.wav"
}

if CLIENT then
	surface.CreateFont( "SpaceMarineCorpsReadoutLarge", {
		font = "Roboto Condensed",
		size = ScreenScale( 16 ),
		weight = 800,
		antialias = true,
		shadow = true
	} )
	
	surface.CreateFont( "SpaceMarineCorpsLabel", {
		font = "Roboto Condensed",
		size = ScreenScale( 7 ),
		weight = 700,
		antialias = true,
		shadow = true
	} )
end
