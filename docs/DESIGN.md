# बनावट और फ़ैसले

| फ़ाइल | काम |
|---|---|
| `scripts/main.gd` | मेन्यू → इंट्रो → गली 1 → गली 2 → एयरपोर्ट |
| `scripts/world/level.gd` | नियम: टाइमर, मिसाइल, चेन, स्टार, जीत/हार |
| `scripts/world/level_data.gd` | तीनों लेवल का नक्शा, रोशनी, गुंडों की जगह |
| `scripts/world/building.gd`, `vehicle.gd`, `debris.gd` | टूटने वाली चीज़ें |
| `scripts/world/landmarks.gd` | पुणे जैसी जगहें (नहीं टूटतीं) |
| `scripts/world/props.gd` | ठेले, स्कूटर, पेड़, लैंप: MultiMesh |
| `scripts/weapons/missile.gd` | मिसाइल मोड़ना |
| `scripts/characters/avatar.gd`, `avatar_defs.gd` | एक कंकाल, सारे अवतार, AnimationTree |
| `scripts/characters/cast_baker.gd` | GLB से तैयार `assets/characters/*.scn` (सिर्फ़ development में) |
| `scripts/core/slowmo.gd` | समय की रफ़्तार, सिर्फ़ यहीं से बदलती है |
| `scripts/core/quality.gd` | कम / मध्यम / ऊँची; खिलाड़ी ने न चुना हो तो fps कम होने पर अपने-आप हल्का |

- **स्टार:** एक मिसाइल से 2 / 4 / 6 गुंडे = 1 / 2 / 3 स्टार। लेवल के स्टार = औसत गुंडे प्रति मिसाइल (2.5 और 4 पर बढ़ते हैं)।
- **स्लो-मो:** उड़ान 0.3x, धमाका 0.14x से 0.38x। मीटर ख़त्म हो तो उड़ान 0.75x।
- **नया अवतार:** `AvatarDefs.HEROES` में एक dictionary जोड़ो (body, रंग, पगड़ी, दाढ़ी...), फिर `tests/bake.tscn` चलाओ। कंकाल और ऐनिमेशन वही रहते हैं।
- **मल्टीप्लेयर बाद में:** `Engine.time_scale` सबको धीमा करता है, इसलिए तब हर चीज़ का अपना समय चाहिए होगा। धमाके अभी से एक ही जगह (`Level.blast`) से जाते हैं।
- **Renderer:** Mobile (Vulkan), 1920x1080 base। UI के नाप 1280x720 में हैं (`stretch/scale` 1.5)।

## दिखावट

मूड: धूप वाला, चटख, साफ़ कार्टून। किसी दूसरे गेम के किरदार, assets या logo की नक़ल नहीं; सब अपना या CC0 (font OFL)।

- **रंग:** UI में गहरा जामुनी कार्ड, पीला = मुख्य बटन और इनाम, आसमानी = सिस्टम, लाल = फ़ायर और ख़तरा (`scripts/ui/ui.gd`)। गुंडे हमेशा लाल-जामुनी, ताकि दूर से पहचाने जाएँ।
- **Toon:** `surface.gdshader` (3 step की रोशनी, rim) और `outline.gdshader` (उल्टा hull, `next_pass`)। Outline सिर्फ़ किरदारों और ख़ास चीज़ों पर: `node(true)`।
- **धूप की छाँव:** `Level.bake_shade()` लेवल खुलते ही और हर धमाके के बाद ज़मीन की छाँव ray से निकालकर texture में रखता है। LightmapGI नहीं, क्योंकि दीवारें टूटती हैं और बनती कोड से हैं। असली shadow सिर्फ़ चलने वाली चीज़ों की, सिर्फ़ High पर, 32 मी तक।
- **पैरों की छाया:** `GroundLight.blob` की चपटी तस्वीर। Decal नहीं, क्योंकि Mobile renderer एक mesh पर 8 ही decal देता है और एक सड़क पर 30+ किरदार होते हैं।
- **जगहें** (`landmarks.gd`, `gate.gd`): शनिवार वाडा, आगा ख़ान पैलेस, शिंदे छत्री, पाताळेश्वर मंडप। सिर्फ़ प्रेरणा, और ये कभी नहीं टूटतीं।
- **एक चीज़ = एक draw call:** `MeshKit` रंग और चमक (matte / `gloss()` / `lit()`) vertex में रखता है। लक्ष्य: 150 draw calls और 1 लाख triangles से कम। कुछ जोड़ने से पहले और बाद `tests/perf.tscn` चलाओ।
- **धमाके:** `Fx` के ठोस गोले (`puff.gdshader`), कोई transparency नहीं। Burst हमेशा `local_coords`, वरना पहले कण ग़लत जगह बनते हैं।
