# Triaged Security Vulnerabilities

This document lists all triaged security vulnerabilities along with their VEX status.

A VEX document is available to [download](vex.json) for automation.

| CVE | Status | Notes |
| --- | ------ | ----- |
| [CVE-2023-2953](triaged/CVE-2023-2953/vex.json) | Not Affected | Fluent Bit does not use this component directly or in the way affected in the CVE. |
| [CVE-2026-107494](triaged/CVE-2026-107494/vex.json) | Not Affected | This affects connections that use the QUIC support in OpenSSL. The agent does not use QUIC. |
| [CVE-2026-124709](triaged/CVE-2026-124709/vex.json) | Not Affected | This affects servers that use the QUIC support in OpenSSL. The agent does not run a QUIC server. |
| [CVE-2026-137992](triaged/CVE-2026-137992/vex.json) | Not Affected | The agent does not load or call Expat. It is in the image only as a dependency of D-Bus, which the agent does not start. |
| [CVE-2026-143951](triaged/CVE-2026-143951/vex.json) | Not Affected | This affects the libdbus library, which is not in the image. The dbus package that scanners report contains no files. |
| [CVE-2026-76641](triaged/CVE-2026-76641/vex.json) | Not Affected | The agent does not load or call Expat. It is in the image only as a dependency of D-Bus, which the agent does not start. |
