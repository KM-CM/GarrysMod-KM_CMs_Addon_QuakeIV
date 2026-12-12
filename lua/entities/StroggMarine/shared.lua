AddCSLuaFile()
DEFINE_BASECLASS "BaseActor"

sound.Add {
	name = "StroggMarineTaunt",
	channel = CHAN_AUTO,
	level = 130,
	sound = {
		"Strogg/Marine/Vo/Duhenkhaii.wav",
		"Strogg/Marine/Vo/Kieueh.wav",
		"Strogg/Marine/Vo/Kritaah.wav",
		"Strogg/Marine/Vo/Kunaah.wav",
		"Strogg/Marine/Vo/Kuneh.wav",
		"Strogg/Marine/Vo/Pishdaa.wav",
		"Strogg/Marine/Vo/Ukuuchu.wav",
		"Strogg/Marine/Vo/Umarazdit.wav",
		"Strogg/Marine/Vo/Yekiczuah.wav",
		"Strogg/Marine/Vo/Yekuuchu.wav",
		"Strogg/Marine/Vo/Yetmaov.wav"
	}
}

sound.Add {
	name = "StroggMarineDeath",
	channel = CHAN_AUTO,
	level = 80,
	sound = {
		"Strogg/Marine/Die1.wav",
		"Strogg/Marine/Die2.wav",
		"Strogg/Marine/Die3.wav",
		"Strogg/Marine/Die4.wav",
		"Strogg/Marine/Die5.wav"
	}
}

sound.Add {
	name = "StroggMarineStep",
	channel = CHAN_BODY,
	level = 80,
	sound = {
		"quake4/strogg_marine/default1.ogg",
		"quake4/strogg_marine/default2.ogg",
		"quake4/strogg_marine/default3.ogg",
		"quake4/strogg_marine/default4.ogg"
	}
}

if SERVER then include "Server.lua" end

scripted_ents.Register( ENT, "StroggMarine" )
