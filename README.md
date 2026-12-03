# Amfetamine

Custom semi-tethered jailbreak for tethered-downgraded **iOS 14.5.1** on **A13** devices, powered by **Hemlock** (`puaf_physpuppet`), **Fugu14** PPL/PAC bypass, **Procursus**, **libhooker**, and **Sileo**.

Built specifically to work offline on tethered downgrades (such as **SurrealRa1n**) where stock Taurine fails with `ERR_JAILBREAK` while trying to fetch or validate stock kernelcaches from Apple servers.

---

### Tested & Confirmed Hardware
- **Device:** iPhone 11 Pro Max (`iPhone12,5`, A13 Bionic `t8030`)
- **iOS Version:** iOS 14.5.1 (`18E212`, XNU `7195.100.367`)
- **Downgrade Tool:** SurrealRa1n (tethered boot)
- **Installation:** TrollStore (`ctbypass` signed with `IOSurfaceRootUserClient` entitlement)

---### Preview (Before & After)

| Early Prototype (Non-working) | v2.0.0 Release (Working) |
| :---: | :---: |
<img width="591" height="1280" alt="image" src="https://github.com/user-attachments/assets/f3217545-68b3-4448-a0ac-4cab41f8820f" />
<img width="591" height="1280" alt="image" src="https://github.com/user-attachments/assets/aeb6a111-e119-4d83-a6bb-aec85c6cd09f" />


### Key Changes Over Stock Taurine
- **Offline Bundled Kernelcache:** Pre-extracted `kernelcache` for `iPhone12,5` (`18E212`) embedded directly in the app bundle — no network calls to Apple servers required.
- **Hemlock + IOSurface Fixes for 14.5.1:**
  - Added `IOSurfaceRootUserClient` entitlement for TrollStore builds.
  - Corrected `IOSurfaceRootUserClient` method selector (`33`) and removed early invalid `selector 6` call on XNU `7195.100.367`.
  - Guarded dangling PUAF pages (`pages_are_dangling`) on rollback to prevent teardown kernel panics.
- **Odyssey-Inspired UI (`v2.0.0+`):** Clean gradient interface with live `CONSOLE` log window, device hardware pill, `Enable Tweaks` and `Restore RootFS` toggles.

---

### Installation & Usage
1. Download the latest `Amfetamine.ipa` from [Releases]
2. Install it via **TrollStore**.
3. Boot your downgraded device using **SurrealRa1n** (`Just Boot`).
4. Open **Amfetamine** and tap **Jailbreak**.
5. When prompted on the first run, reboot the device, boot again via `Just Boot`, and tap **Jailbreak** once more — **Sileo** and tweak injection (`libhooker`) will be active.

---

### Credits
Huge thanks to **staturnz (`staturnzz`)**, the creator of **Amethyst**, whose work and `hemlock` integration made this project possible! 
https://github.com/staturnzz/amethyst/
https://github.com/staturnzz/amethyst/
https://github.com/staturnzz/amethyst/

- **Taurine / Odyssey Team** (CoolStar & contributors) — base jailbreak, libhooker, Procursus, Sileo
- **Linus Henze** — Fugu14 PPL/PAC bypass
- **Felix Poulsen (`felix-pb`)** — KFD / `puaf_physpuppet` primitives
- **SurrealRa1n** — tethered downgrade & boot chain

