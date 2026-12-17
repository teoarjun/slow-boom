# स्लो-बूम (Slow-Boom)

स्लो-मोशन मिसाइल वाला थर्ड-पर्सन ऐक्शन गेम, पुणे की एक शाम में। Godot **4.8-stable** (standard, mono नहीं), GDScript।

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

गेमपैड और टच भी चलते हैं। Linux पर टच बटन देखने के लिए: `godot --path . -- --touch`

## टेस्ट

```bash
godot --headless --path . res://tests/autotest.tscn                  # पूरा गेम अपने-आप खेलता है
godot --path . res://tests/autotest.tscn -- --shots=/tmp/shots       # साथ में स्क्रीनशॉट (फ़ोल्डर पहले से हो)
godot --path . res://tests/shots.tscn -- --out=/tmp/shots            # हर जगह और मेन्यू की तस्वीरें, बिना खेले
godot --path . res://tests/perf.tscn                                 # इस GPU पर fps
```

## Build

- Linux: `mkdir -p build/linux && godot --headless --path . --export-release Linux`
- iPhone: [docs/IOS.md](docs/IOS.md)
- कोड की बनावट और फ़ैसले: [docs/DESIGN.md](docs/DESIGN.md)

Font: Rajdhani (SIL OFL, `assets/fonts/OFL.txt`)। मॉडल, ऐनिमेशन और आवाज़ें कोड से बनती हैं।
