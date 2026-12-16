# Triaged Security Vulnerabilities

This document lists all triaged security vulnerabilities along with their VEX status.

A VEX document is available to [download](vex.json) for automation.

| CVE | Status | Notes |
| --- | ------ | ----- |
| [CVE-2023-2953](triaged/CVE-2023-2953/vex.json) | Not Affected | Fluent Bit does not use this component directly or in the way affected in the CVE. |
| [CVE-2026-102010](triaged/CVE-2026-102010/vex.json) | Not Affected | This affects programs that use the priority queue from the GNU pb_ds library. The agent does not use that library. |
| [CVE-2026-10536](triaged/CVE-2026-10536/vex.json) | Not Affected | This affects applications that set HTTP/2 stream dependencies in libcurl. The agent uses libcurl only to fetch Kafka OAuth tokens, and does not set them. |
| [CVE-2026-107494](triaged/CVE-2026-107494/vex.json) | Not Affected | This affects connections that use the QUIC support in OpenSSL. The agent does not use QUIC. |
| [CVE-2026-115488](triaged/CVE-2026-115488/vex.json) | Not Affected | This needs a build option (MBEDTLS_SSL_VARIABLE_BUFFER_LENGTH) that is off in the Mbed TLS library in the image. It also affects only servers, and the agent uses Mbed TLS only as a client. |
| [CVE-2026-115489](triaged/CVE-2026-115489/vex.json) | Not Affected | This affects applications that call mbedtls_x509_dn_gets() directly. Nothing in the image does. |
| [CVE-2026-115490](triaged/CVE-2026-115490/vex.json) | Affected | Only the slim image is affected, when the git_config input reads an HTTPS repository. In that case, use the standard image, which uses OpenSSL for Git. No fix is available yet. |
| [CVE-2026-115491](triaged/CVE-2026-115491/vex.json) | Not Affected | This affects TLS servers that use Mbed TLS. The agent uses Mbed TLS only as a client, to read Git repositories. |
| [CVE-2026-115492](triaged/CVE-2026-115492/vex.json) | Not Affected | This affects devices that run code from flash memory, with Mbed TLS built to keep its AES tables there. That build option is off in the library in the image. |
| [CVE-2026-115493](triaged/CVE-2026-115493/vex.json) | Affected | Only the slim image is affected, when the git_config input reads an HTTPS repository. If untrusted users can run code on the same host, use the standard image. No fix is available yet. |
| [CVE-2026-116375](triaged/CVE-2026-116375/vex.json) | Not Affected | This affects TLS servers that use Mbed TLS. The agent uses Mbed TLS only as a client, to read Git repositories. |
| [CVE-2026-116462](triaged/CVE-2026-116462/vex.json) | Not Affected | This affects applications that check certificate revocation lists with Mbed TLS. The agent does not load any revocation lists. |
| [CVE-2026-11856](triaged/CVE-2026-11856/vex.json) | Not Affected | This affects applications that use Digest authentication and then reuse a libcurl handle for another host. The agent does neither. |
| [CVE-2026-124709](triaged/CVE-2026-124709/vex.json) | Not Affected | This affects servers that use the QUIC support in OpenSSL. The agent does not run a QUIC server. |
| [CVE-2026-137992](triaged/CVE-2026-137992/vex.json) | Not Affected | The agent does not load or call Expat. It is in the image only as a dependency of D-Bus, which the agent does not start. |
| [CVE-2026-143951](triaged/CVE-2026-143951/vex.json) | Not Affected | This affects the libdbus library, which is not in the image. The dbus package that scanners report contains no files. |
| [CVE-2026-146837](triaged/CVE-2026-146837/vex.json) | Not Affected | This affects programs that call the catopen function in glibc. Neither the agent nor any other file in the image calls it. |
| [CVE-2026-146838](triaged/CVE-2026-146838/vex.json) | Not Affected | This affects programs that run in a locale with the CP1255 or CP1258 character set. The image does not contain such a locale. |
| [CVE-2026-18924](triaged/CVE-2026-18924/vex.json) | Not Affected | This affects applications that accept HTTP/2 server push in libcurl. The agent does not turn on server push. |
| [CVE-2026-19931](triaged/CVE-2026-19931/vex.json) | Not Affected | This affects Negotiate authentication in curl. The agent uses libcurl only to fetch Kafka OAuth tokens, and does not turn on Negotiate. |
| [CVE-2026-76641](triaged/CVE-2026-76641/vex.json) | Not Affected | The agent does not load or call Expat. It is in the image only as a dependency of D-Bus, which the agent does not start. |
| [CVE-2026-86414](triaged/CVE-2026-86414/vex.json) | Under Investigation | No additional information provided. |
| [CVE-2026-8926](triaged/CVE-2026-8926/vex.json) | Not Affected | This affects curl when it reads passwords from a .netrc file. The agent does not turn on .netrc support. |
| [CVE-2026-9079](triaged/CVE-2026-9079/vex.json) | Not Affected | This affects applications that clear proxy credentials on a libcurl handle and then reuse it. The agent does not set or clear proxy credentials in libcurl. |
| [CVE-2026-92388](triaged/CVE-2026-92388/vex.json) | Not Affected | This affects FTP wildcard downloads in libcurl. The agent allows libcurl to use only HTTP and HTTPS. |
| [CVE-2026-95619](triaged/CVE-2026-95619/vex.json) | Not Affected | This needs a request for an extremely large amount of aligned memory. In the agent, only RocksDB makes such requests, and their sizes do not come from the data it processes. |
