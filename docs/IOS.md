# MacBook से iPhone पर टेस्ट-बिल्ड

यह हिस्सा अभी जाँचा नहीं गया है: iOS एक्सपोर्ट macOS + Xcode से ही होता है।

1. MacBook पर ठीक वही Godot डालो जो `.godot-version` में लिखा है (4.8-stable, standard) और उसके export templates।
2. `brew install git-lfs && git lfs install`, फिर repo clone करो।
3. Godot में Project > Export > iOS खोलो। **App Store Team ID** भरो और **Bundle Identifier** को `com.example.slowboom` से बदलकर अपना रखो।
4. Export Project दबाओ; `build/ios/` में Xcode प्रोजेक्ट बनेगा।
5. Xcode में खोलो, Signing में अपनी team चुनो, iPhone लगाओ और Run दबाओ।

iPhone पर देखने वाली बातें: fps, अंगूठे से मिसाइल मुड़ना, notch के पास HUD, आवाज़।
