# Android SDK compatibility

Source: reactive_ble_mobile 5.6.0 from pub.dev, MIT license (see LICENSE).

The Android module uses compileSdkVersion and targetSdkVersion 36 for the
NIVORA Android toolchain. The upstream package sets both to 37. Its upstream
Dart test directory is omitted from this application copy.

When upgrading, review the upstream Android build configuration and remove
the path override once the supported SDK toolchain can compile it directly.

The Android Kotlin compile task is non-incremental for this module because
switching from the pub cache to the local source left incomplete class outputs
on the workstation. The generated Flutter registrant is left unchanged.
