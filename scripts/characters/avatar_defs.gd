class_name AvatarDefs
## Every character is data on the same skeleton. Add a dictionary here = a new avatar.
## Keys: skin, shirt, pants, shoes, hair, hat (short, cap, hood, long, ponytail, turban, bald),
## hat_col, plus optional jacket, vest, belly (width multiplier), beard, moustache, glasses,
## scarf, mask, gloves, bare (no sleeves), robot, and the glowing trim / visor colours.

const HEROES: Array[Dictionary] = [
	{"name": "मीरा", "model": true, "hold": "hold_look", "role": "फ़ील्ड एजेंट", "skin": "bf8d6b", "shirt": "17181d", "jacket": "b8b1a3", "pants": "1b1d24", "shoes": "14151a", "hat": "long", "hat_col": "000000", "hair": "8a6238", "trim": "62e6e8"},
	{"name": "वीर", "role": "विस्फोटक विशेषज्ञ", "skin": "a8744e", "shirt": "3a3d42", "jacket": "2d323b", "pants": "23262c", "shoes": "171310", "hat": "short", "hat_col": "000000", "hair": "17110e", "beard": true, "trim": "ffa64d"},
	{"name": "तारा", "role": "ड्रोन पायलट", "skin": "9c6a48", "shirt": "1a1b20", "jacket": "5a1f2a", "pants": "202228", "shoes": "14151a", "hat": "ponytail", "hat_col": "8c8f96", "hair": "15100e", "trim": "ff7a6b"},
	{"name": "गोलू", "role": "मैदान का पुराना खिलाड़ी", "skin": "ac7a54", "shirt": "2a2c2e", "jacket": "4a4a38", "pants": "2a2620", "shoes": "1c1612", "hat": "turban", "hat_col": "8a3418", "hair": "1b1512", "beard": true, "moustache": true, "belly": 1.2, "trim": "ffc46b"},
	{"name": "रोबो-7", "role": "प्रोटोटाइप", "skin": "aeb6bf", "shirt": "8a929c", "pants": "2b3038", "shoes": "1a1d22", "hat": "bald", "hat_col": "000000", "hair": "000000", "gloves": "2b3038", "robot": true, "trim": "62e6e8"},
]

## Goons carry a red visor so they read at a distance in the dark.
const GOONS: Array[Dictionary] = [
	{"name": "गुंडा", "skin": "a8744e", "shirt": "30323a", "pants": "24262d", "shoes": "121317", "hat": "hood", "hat_col": "30323a", "hair": "14100e", "mask": "16171b", "visor": "ff4a38", "gloves": "16171b", "vest": true},
	{"name": "पहलवान", "skin": "8e5f3f", "shirt": "4a2426", "pants": "26272e", "shoes": "121317", "hat": "bald", "hat_col": "000000", "hair": "14100e", "beard": true, "visor": "ff4a38", "belly": 1.22, "vest": true, "bare": true},
	{"name": "चश्मा", "skin": "b07e5a", "shirt": "3d4034", "pants": "2a2b2c", "shoes": "121317", "hat": "cap", "hat_col": "1e2024", "hair": "14100e", "mask": "16171b", "visor": "ff4a38", "gloves": "16171b", "vest": true},
]

const HOSTAGES: Array[Dictionary] = [
	{"name": "यात्री", "skin": "b98560", "shirt": "d8d2c4", "pants": "4a6076", "shoes": "3a2c22", "hat": "ponytail", "hat_col": "8c8f96", "hair": "1a1310"},
	{"name": "पायलट", "skin": "a06e4a", "shirt": "e4e6ea", "pants": "1c2436", "shoes": "14151a", "hat": "cap", "hat_col": "1c2436", "hair": "1a1310"},
	{"name": "चाचा", "skin": "b98a66", "shirt": "cdbb93", "pants": "cfc9bb", "shoes": "3a2c22", "hat": "bald", "hat_col": "000000", "hair": "b9b9b9", "moustache": true, "glasses": true, "belly": 1.15},
]
