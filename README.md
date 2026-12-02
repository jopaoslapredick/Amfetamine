# Amfetamine

Because stock Taurine is a 3-year-old fossil that has a mental breakdown the second it sees a tethered downgrade.

If you've ever tried jailbreaking an A12/A13 device on a SurrealRa1n iOS 14.5.1 downgrade, you know the drill: Taurine spends 10 seconds flexing, finds `/private/preboot`, stares at a patched `kernelcache` like a deer in headlights, and immediately pukes `Unable to extract kernel` -> `ERR_JAILBREAK`. Touching `preboot` yourself just nukes your bootchain. Brilliant engineering, CoolStar.

**Amfetamine** exists to drag Taurine's corpse across the finish line:
- **Kills the broken `/private/preboot` extractor:** Ships clean board kernelcaches (`iphone11b` / `iphone12b`) straight inside the `.ipa` so Taurine's fragile IM4P parser stops crying and actually lets `KernelPatchfinder` do its job.
- **Swaps the engine for Hemlock:** Uses **Hemlock** (`puaf_physpuppet` from Amethyst) to kick the kernel door open on A12/A13 instead of relying solely on Taurine's dusty exploit path (keeps `kfd` as a fallback just in case).
- **Keeps the only good part of Taurine:** Hands off the primitives to Fugu14's PPL bypass, remounts RootFS, and deploys Procursus + `libhooker`.

### Target Hardware (SurrealRa1n iOS 14.5.1 / `18E212`)
- **A12 (`iphone11b`):** iPhone XS, XS Max, XR
- **A13 (`iphone12b`):** iPhone 11, 11 Pro, 11 Pro Max, SE (2nd gen)

### Status
Untested on bare metal yet (not sacrificing my daily driver's tether for this). Builds clean in CI — if you have a spare A12/A13 sitting on a 14.5.1 downgrade and are tired of `ERR_JAILBREAK`, grab the `.ipa` from Actions/Releases and drop `idevicesyslog` or panic logs in Issues.


For questions

Dm:pastesense_13174


### Credits
- **Huge thanks to [staturnzz/amethyst](https://github.com/staturnzz/amethyst)** — for the core exploits (`Hemlock` / `puaf_physpuppet`) that actually make this work.
- **felix-pb & Alfie CG** — for `puaf_physpuppet` / `kfd` and `Trigon`.
- **Odyssey Team** — for Taurine's post-exploit & `libhooker` (still decent once you stop it from choking on `preboot`). P.S. and for the dogshit support
- **Linus Henze** — for the Fugu14 PPL bypass.

No warranty. If it bootloops your tether, re-boot it and send logs.
