class_name AvatarDefs
## Every character is data on the same skeleton. Add a dictionary here = a new avatar.
## Keys: skin, shirt, pants, shoes, hat, hat_col, hair, plus optional
## jacket, belly (width multiplier), moustache, glasses, scarf, mask, robot.

const HEROES: Array[Dictionary] = [
	{"name": "मीरा", "skin": "d9a074", "shirt": "26222e", "jacket": "f0e9dc", "pants": "26222e", "shoes": "5a4636", "hat": "long", "hat_col": "000000", "hair": "a8683a"},
	{"name": "वीर", "skin": "c98a5b", "shirt": "ff7a1f", "pants": "4a4f3a", "shoes": "3a2a20", "hat": "helmet", "hat_col": "3d6ea8", "hair": "2a1a14", "scarf": "ffe14a"},
	{"name": "तारा", "skin": "b87548", "shirt": "ff4f87", "pants": "5b2fa0", "shoes": "ffffff", "hat": "ponytail", "hat_col": "ffd23f", "hair": "24140f", "scarf": "29c4d9"},
	{"name": "गोलू", "skin": "d89a68", "shirt": "ffb01f", "pants": "8a3d1f", "shoes": "402a1c", "hat": "turban", "hat_col": "e8344e", "hair": "2a1a14", "moustache": true, "belly": 1.35},
	{"name": "रोबो-7", "skin": "bfd4e0", "shirt": "2fb8ff", "pants": "5a6b7a", "shoes": "ff7a1f", "hat": "antenna", "hat_col": "ff3b4e", "hair": "bfd4e0", "robot": true},
]

const GOONS: Array[Dictionary] = [
	{"name": "गुंडा", "skin": "c08a5c", "shirt": "8a3fd1", "pants": "2d2440", "shoes": "1a1420", "hat": "cap", "hat_col": "3a1d5c", "hair": "1a1420", "mask": "1f1830"},
	{"name": "पहलवान", "skin": "a86c42", "shirt": "d1344a", "pants": "2d2440", "shoes": "1a1420", "hat": "bald", "hat_col": "000000", "hair": "1a1420", "moustache": true, "belly": 1.45},
	{"name": "चश्मा", "skin": "d09a6c", "shirt": "413a5e", "pants": "6b2f8f", "shoes": "1a1420", "hat": "spikes", "hat_col": "7dff3f", "hair": "1a1420", "glasses": true},
]

const HOSTAGES: Array[Dictionary] = [
	{"name": "यात्री", "skin": "c98a5b", "shirt": "ffffff", "pants": "4a90d9", "shoes": "5a3a20", "hat": "ponytail", "hat_col": "ff9a1f", "hair": "2a1a14"},
	{"name": "पायलट", "skin": "b87548", "shirt": "f4f7ff", "pants": "1d2c50", "shoes": "1a1420", "hat": "cap", "hat_col": "1d2c50", "hair": "2a1a14"},
	{"name": "चाचा", "skin": "d89a68", "shirt": "ffe28a", "pants": "f7f2e6", "shoes": "5a3a20", "hat": "bald", "hat_col": "000000", "hair": "e8e8e8", "moustache": true, "glasses": true, "belly": 1.2},
]
