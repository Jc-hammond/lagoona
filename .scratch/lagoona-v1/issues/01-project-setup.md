# 01: Project setup

**What to build:** The app builds and launches on iPhone and iPad (iOS 27 minimum) as "Lagoona" with the supplied icon, shows a placeholder screen in the Lagoon theme, and has unit (Swift Testing) and UI (XCUITest) test targets that run green. Mac and Vision Pro destinations are removed. Spec: docs/specs/lagoona-v1.md.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Supported destinations are iPhone and iPad only; deployment target iOS 27
- [ ] Display name "Lagoona"; app icon set from the supplied artwork (1024 px)
- [ ] Lagoon light/dark theme tokens available to views (values from the design system board)
- [ ] Space Grotesk / Manrope (or chosen system fallback) wired for digits and UI text
- [ ] Unit test target and UI test target exist and pass on CI-less local run (xcodebuild test)
- [ ] Template playground/hello-world code removed
