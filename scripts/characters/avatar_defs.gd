class_name AvatarDefs
## Every character is a Quaternius body (CC0) plus colours. Add a dictionary here, run
## tests/bake.tscn, and the new avatar is ready: same skeleton, same animations.
## body: file in assets/source/quaternius.  colours: material name -> hex.
## Optional: jacket (long sleeves over the skin), shirt (open front), hair_long, turban, beard,
## cap, hide (mesh names to drop), head (scale), wide, iris, eye (the material its eyes use).
## Painted models: glb (already bound to the Quaternius skeleton), textured, texture, reach (arm-pose scale).

const HEROES: Array[Dictionary] = [
	{"id": "commando", "name": "कमांडो", "role": "स्लो-बूम कमांडो", "glb": "res://assets/source/commando/commando.glb", "textured": true, "texture": "res://assets/characters/commando_albedo.png", "reach": 0.83, "outline": 0.018},
	{"id": "meera", "name": "मीरा", "role": "फ़ील्ड एजेंट", "body": "blonde", "colours": {"White": "f6e7c8", "Orange": "34406e", "Grey": "ffffff", "Hair_Blond": "ffc83d", "Hair_Brown": "c98a2b", "Skin": "f2a878"}, "eye": "Brown", "iris": "1fa6a0", "jacket": "f2d79c", "shirt": "2d3050", "hair_long": "ffc83d", "trim": "2fe0d0"},
	{"id": "veer", "name": "वीर", "role": "विस्फोटक विशेषज्ञ", "body": "adventurer", "colours": {"LightGreen": "ff8a2b", "Green": "e0641a", "Brown2": "2f5fa8", "Brown": "ffd23f", "Skin": "d99058", "Hair": "3a2420", "Eyebrows": "3a2420", "Grey": "ffffff", "Black": "37406b"}},
	{"id": "tara", "name": "तारा", "role": "ड्रोन पायलट", "body": "punk_f", "colours": {"Pink": "ff3f9a", "Black": "3b2f6b", "Grey": "ffe14a", "Skin": "c97f4e", "Hair_Brown": "5a2a1e"}, "eye": "Brown", "iris": "7a35c9"},
	{"id": "golu", "name": "गोलू", "role": "मैदान का पुराना खिलाड़ी", "body": "casual", "colours": {"White": "a5562a", "Red_Dark": "a5562a", "LightBrown": "1fae6b", "LightBlue": "f0dca8", "Skin": "c98250", "Skin_Darker": "b36f40", "Hair": "3a2420", "Eyebrows": "3a2420"}, "turban": "ff6a1f", "beard": "3a2420", "wide": 1.18},
	{"id": "robo", "name": "रोबो-7", "role": "प्रोटोटाइप", "body": "astronaut", "colours": {"SciFi_Light_Accent": "ff8a1f", "SciFi_Light": "f4f7ff", "SciFi_MainDark": "2b3a73", "SciFi_Main": "3f8cff", "Grey": "c8d2ea"}},
]

## Goons all wear red and purple so they read at a glance against the bright street.
const GOONS: Array[Dictionary] = [
	{"id": "goon_a", "name": "गुंडा", "body": "punk_m", "colours": {"Black": "8a2be2", "White": "ff3b3b", "LightBlue": "3a2a66", "Red": "ff3b3b", "Red_Dark": "ff3b3b", "Skin": "c98250", "Eyebrows": "2a1a1a", "Earrings": "ffd23f"}},
	{"id": "goon_b", "name": "पहलवान", "body": "beach", "colours": {"White": "d62f4b", "Red_Dark": "4a2a86", "LightBrown": "3a2a66", "Skin": "b8703f", "Hair": "2a1a1a", "Eyebrows": "2a1a1a", "Earrings": "ffd23f"}, "wide": 1.22, "beard": "2a1a1a"},
	{"id": "goon_c", "name": "चश्मा", "body": "swat", "colours": {"Swat": "7a35c9", "Swat_Black": "3a2a66", "Skin": "c98250", "Visor": "ff3b3b"}},
]

const HOSTAGES: Array[Dictionary] = [
	{"id": "guest_a", "name": "यात्री", "body": "lady", "colours": {"LimeGreen": "ff9f1c", "Red": "4a2418", "Brown": "4a2418", "Gold": "e63973", "Skin": "d99058"}, "eye": "Brown", "brows_in_eye": true},
	{"id": "guest_b", "name": "पायलट", "body": "business", "colours": {"Suit": "2f5fd0", "Black": "2b2d4a", "White": "ffffff", "Tie": "ffd23f", "Skin": "c98250", "Hair": "3a2420", "Eyebrows": "3a2420"}, "cap": "2f5fd0"},
	{"id": "guest_c", "name": "चाचा", "body": "casual", "colours": {"White": "8a5a3a", "Red_Dark": "8a5a3a", "LightBrown": "38b6c9", "LightBlue": "f4f0e4", "Skin": "d99058", "Skin_Darker": "c07a48", "Hair": "e8e8f0", "Eyebrows": "e8e8f0"}, "beard": "e8e8f0", "wide": 1.1},
]
