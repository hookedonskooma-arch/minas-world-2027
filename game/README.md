# Mina’s World

This Godot 4.7 project includes the full town, local saves, the mural studio, and the avatar creator. Open project.godot in Godot and press F5.

- Settings offers English, Japanese, or the device language.
- On a keyboard, move with WASD or the arrows, E to interact, and Tab for the notebook.
- On iPad, drag the left stick and use the on-screen buttons. Paint directly on the mural canvas with a finger.
- To preview touch controls on a desktop, launch Godot with the user argument --touch-controls after --.

## Install on an iPad

On a Mac with Xcode and the matching Godot export templates installed, open Project > Export and select the iPad preset. Set the Apple team ID and change the bundle identifier if you need a unique one for your Apple account. Export to a new folder and open the generated Xcode project. Select your signing team and paired iPad, then build and run. The app icon comes from assets/minas-icon.png.

The project was tested with simulated screen touch and drag events on Windows at a landscape iPad aspect ratio. Native signing and device testing are still required.
