# Optional stock Gboard calibration job

This is a separate, non-publishing QA workflow on the Synapse development
branch. It only runs with an explicit [ANDROID-QA] marker in a genuine [OTA]
milestone commit, on a standard free public-repository GitHub-hosted Linux
runner. The ordinary iPhone build/test and SideStore publication workflow
is unchanged.

The job boots the pinned official Google Play Android emulator image, with
hardware acceleration required. It stops rather than using software TCG if
that is unavailable. Only the isolated emulator may be accessed. It verifies
the stock Gboard package, exact requested 18.0.3.954559732 version, and uses
a synthetic permissionless local fixture. The fixture must verify English
(India) and normal correction setup, exact raw input and real visible QWERTY
key interactions. No hidden settings, APK mirrors, sign-in, raw data
extraction, or private text. If the exact version, language, accessibility
or readiness controls cannot be verified, no accuracy score is produced.

A pass means only that the 3 warm-up and 15 calibration controls meet the
defined readiness thresholds. It is not a matched blind benchmark, real
iPhone comparison, or speed score. No proprietary image/APK or signing key
is committed or redistributed. A separate fresh matched benchmark is
required after calibration.
