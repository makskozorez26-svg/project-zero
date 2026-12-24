# PROJECT ZERO - Godot 4.3 prototype

This is a mobile-first first-person shooter prototype. It contains a greybox industrial arena, five basic enemies, hitscan shooting, ammo/reload, health and touch controls.

## Phone-only free Android APK build

The repository includes `.github/workflows/android-apk.yml` for a free GitHub Actions build. No paid plugin, paid asset pack or paid build service is required. GitHub's free-tier usage limits still apply.

### Upload from an Android phone
1. Download this ZIP and extract it using your phone's file manager.
2. Open https://github.com in your browser and create/sign in to a free account.
3. Create a new repository named `project-zero`. Public is simplest for free Actions usage.
4. In the repository, use **Add file -> Upload files**. Upload the CONTENTS of the extracted folder, including the hidden `.github` folder and its workflow file. If your file manager hides dot-folders, enable showing hidden files before selecting the project.
5. Commit the upload to the `main` branch.
6. Open the repository's **Actions** tab. If GitHub asks, enable workflows.
7. Open **Build Android APK** and press **Run workflow**. A push to `main` also starts a build.
8. When the run finishes successfully, open it and download the `PROJECT_ZERO-debug-apk` artifact.
9. Extract the artifact ZIP and install `PROJECT_ZERO-debug.apk`. Android may ask permission to install apps from the browser or file manager.

### Important
- The APK is a debug test build, not a Play Store release.
- The CI workflow uses the Godot 4.3 Android export container. If the run fails, open the failed run and copy the first red error block; it will identify what needs fixing.
- Do not upload signing keys or passwords to the repository.
- Google Play publication requires a signed release Android App Bundle (AAB), store listing assets, a privacy policy if applicable, and compliance with current Play policies.

## Desktop controls
- WASD: move
- Mouse: look
- Left mouse: fire
- R: reload
- Space: jump
- Esc: release mouse
