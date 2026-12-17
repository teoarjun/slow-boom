# Test build from a MacBook to an iPhone

Not tested yet: an iOS export needs macOS and Xcode.

1. On the MacBook, install exactly the Godot version in `.godot-version` (4.8-stable, standard) and its export templates.
2. Run `brew install git-lfs && git lfs install`, then clone the repo.
3. In Godot, open Project > Export > iOS. Fill in the **App Store Team ID** and change the **Bundle Identifier** from `com.example.slowboom` to your own.
4. Press Export Project; the Xcode project appears in `build/ios/`.
5. Open it in Xcode, choose your team under Signing, connect the iPhone and press Run.

Check on the iPhone: fps, steering the missile with the thumb, HUD near the notch, sound.
