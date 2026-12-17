# स्लो-बूम (Slow-Boom)

स्लो-मोशन मिसाइल वाला थर्ड-पर्सन ऐक्शन गेम, पुणे की धूप भरी गलियों में, चटख कार्टून अंदाज़ में। पहले फ़ोन के लिए बना है। Godot **4.8-stable** (standard, mono नहीं), GDScript।

## चलाना

```bash
git lfs install && git clone <repo> && cd slow-boom
godot --path .                 # खेलो
godot -e --path .              # एडिटर
```

| बटन | काम |
|---|---|
| WASD / तीर, Shift, Space | चलो, तेज़, कूदो |
| माउस | देखो; उड़ान में मिसाइल मोड़ो (WASD से भी) |
| बायाँ क्लिक / F | मिसाइल चलाओ; उड़ान में दोबारा दबाओ तो वहीं धमाका |
| V | हीरो का चेहरा देखो |
| R / Esc | लेवल फिर से / मेन्यू |

गेमपैड और टच भी चलते हैं। Linux पर टच बटन देखने के लिए: `godot --path . --resolution 1600x720 -- --touch`

## टेस्ट

```bash
godot --headless --path . res://tests/autotest.tscn                  # पूरा गेम अपने-आप खेलता है
godot --path . res://tests/autotest.tscn -- --shots=/tmp/shots       # साथ में स्क्रीनशॉट (फ़ोल्डर पहले से हो)
godot --path . res://tests/shots.tscn -- --out=/tmp/shots            # हर जगह और मेन्यू की तस्वीरें, बिना खेले
godot --path . res://tests/fx_shots.tscn -- /tmp/shots               # मिसाइल और धमाका
godot --path . --resolution 1600x720 res://tests/ui_shots.tscn -- --out=/tmp/shots --touch   # HUD और टच बटन
godot --headless --path . res://tests/bake.tscn                      # AvatarDefs बदलने के बाद किरदार दोबारा बनाओ
godot --path . res://tests/perf.tscn                                 # इस GPU पर fps
```

## Build

- Linux: `mkdir -p build/linux && godot --headless --path . --export-release Linux`
- Android: `mkdir -p build/android && godot --headless --path . --export-debug Android`
- iPhone: [docs/IOS.md](docs/IOS.md)
- कोड की बनावट और फ़ैसले: [docs/DESIGN.md](docs/DESIGN.md)

Font: Baloo 2 (SIL OFL, `assets/fonts/OFL.txt`)। किरदार: Quaternius (CC0, `assets/source/quaternius/LICENSE.txt`)। बाक़ी मॉडल और आवाज़ें कोड से बनती हैं।
