# 010 Project Structure Cleanup

Area: Core
Status: done

## Goal

Reduce project-structure drift without changing app behavior.

## Scope

- Add Xcode and local verification artifacts to `.gitignore`.
- Move root-level Core source files into owned folders.
- Keep Xcode project references aligned with moved files.
- Update project state documentation.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Notes

- Do not split large Swift files in this task; move files only.
- Keep behavior unchanged.
- Moved Core source files into domain folders and updated Xcode references.
- Added Xcode/local verification artifact ignore rules.
- Verified with the generic iOS Simulator build.
