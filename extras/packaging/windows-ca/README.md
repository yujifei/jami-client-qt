# Windows OpenDHT trust store

This is the unmodified [curl Mozilla CA extract](https://curl.se/ca/cacert-2026-12-03.pem)
from 2026-12-03, distributed under MPL 2.0. See MPL-2.0.txt and
[the source and extraction policy](https://curl.se/docs/caextract.html).

Ship cacert.pem and MPL-2.0.txt under share/jami next to the translations.
For each release check for a newer dated extract, verify the published SHA-256
and update the digest in src/app/main.cpp. Keep the PEM byte-for-byte intact.
OpenDHT respects explicit CA_ROOT_FILE or CA_ROOT_PATH settings. Otherwise
the Windows app loads this verified file, falling back to the system roots
when the bundle is unavailable or changed. No roots are added to Windows.

Run Jami.exe --check-name-service to exercise DNS, TLS and the default name
directory without starting the UI or creating an account. Exit codes 0, 1
and 2 indicate a successful lookup (HTTP 200 or 404), transport/service
failure, or timeout. The probe uses a fixed synthetic username.
