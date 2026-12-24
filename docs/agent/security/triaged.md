# Triaged Security Vulnerabilities

This document lists all triaged security vulnerabilities along with their VEX status.

A VEX document is available to [download](vex.json) for automation.

| CVE | Status | Notes |
| --- | ------ | ----- |
| [CVE-2007-3149](triaged/CVE-2007-3149/vex.json) | Not Affected | This affects sudo, which is not in the image. |
| [CVE-2023-2953](triaged/CVE-2023-2953/vex.json) | Not Affected | Fluent Bit does not use this component directly or in the way affected in the CVE. |
| [CVE-2026-102010](triaged/CVE-2026-102010/vex.json) | Not Affected | This affects programs that use the priority queue from the GNU pb_ds library. The agent does not use that library. |
| [CVE-2026-10536](triaged/CVE-2026-10536/vex.json) | Not Affected | This affects applications that set HTTP/2 stream dependencies in libcurl. Fluent Bit and the agent use libcurl only to fetch Kafka OAuth tokens, and do not set them. |
| [CVE-2026-107161](triaged/CVE-2026-107161/vex.json) | Not Affected | This affects the DIGEST-MD5 plugin for Cyrus SASL, which is not in the image. |
| [CVE-2026-107494](triaged/CVE-2026-107494/vex.json) | Not Affected | This affects connections that use the QUIC support in OpenSSL. The agent does not use QUIC. |
| [CVE-2026-107778](triaged/CVE-2026-107778/vex.json) | Not Affected | This affects servers that accept Kerberos logins. The agent does not accept Kerberos logins. |
| [CVE-2026-107928](triaged/CVE-2026-107928/vex.json) | Not Affected | This affects curl built with GnuTLS. The curl library in the image uses OpenSSL. |
| [CVE-2026-107929](triaged/CVE-2026-107929/vex.json) | Not Affected | This affects applications that choose a network interface for libcurl. The agent does not. |
| [CVE-2026-115488](triaged/CVE-2026-115488/vex.json) | Not Affected | This needs a build option (MBEDTLS_SSL_VARIABLE_BUFFER_LENGTH) that is off in the Mbed TLS library in the image. It also affects only servers, and the agent uses Mbed TLS only as a client. |
| [CVE-2026-115489](triaged/CVE-2026-115489/vex.json) | Not Affected | This affects applications that call mbedtls_x509_dn_gets() directly. Nothing in the image does. |
| [CVE-2026-115490](triaged/CVE-2026-115490/vex.json) | Affected | Only the slim image is affected, when the git_config input reads an HTTPS repository. In that case, use the standard image, which uses OpenSSL for Git. No fix is available yet. |
| [CVE-2026-115491](triaged/CVE-2026-115491/vex.json) | Not Affected | This affects TLS servers that use Mbed TLS. The agent uses Mbed TLS only as a client, to read Git repositories. |
| [CVE-2026-115492](triaged/CVE-2026-115492/vex.json) | Not Affected | This affects devices that run code from flash memory, with Mbed TLS built to keep its AES tables there. That build option is off in the library in the image. |
| [CVE-2026-115493](triaged/CVE-2026-115493/vex.json) | Affected | Only the slim image is affected, when the git_config input reads an HTTPS repository. If untrusted users can run code on the same host, use the standard image. No fix is available yet. |
| [CVE-2026-116375](triaged/CVE-2026-116375/vex.json) | Not Affected | This affects TLS servers that use Mbed TLS. The agent uses Mbed TLS only as a client, to read Git repositories. |
| [CVE-2026-116462](triaged/CVE-2026-116462/vex.json) | Not Affected | This affects applications that check certificate revocation lists with Mbed TLS. The agent does not load any revocation lists. |
| [CVE-2026-11856](triaged/CVE-2026-11856/vex.json) | Not Affected | This affects applications that use Digest authentication and then reuse a libcurl handle for another host. Fluent Bit and the agent do neither. |
| [CVE-2026-12064](triaged/CVE-2026-12064/vex.json) | Not Affected | This affects only the curl command, not libcurl. The agent does not run the curl command. |
| [CVE-2026-124709](triaged/CVE-2026-124709/vex.json) | Not Affected | This affects servers that use the QUIC support in OpenSSL. The agent does not run a QUIC server. |
| [CVE-2026-13608](triaged/CVE-2026-13608/vex.json) | Not Affected | This affects LDAP requests in curl. The agent allows libcurl to use only HTTP and HTTPS. |
| [CVE-2026-137717](triaged/CVE-2026-137717/vex.json) | Not Affected | This affects the Kerberos server (KDC), which is not in the image. |
| [CVE-2026-137992](triaged/CVE-2026-137992/vex.json) | Not Affected | The agent does not load or call Expat. It is in the image only as a dependency of D-Bus, which the agent does not start. |
| [CVE-2026-143951](triaged/CVE-2026-143951/vex.json) | Not Affected | This affects the libdbus library, which is not in the image. The dbus package that scanners report contains no files. |
| [CVE-2026-144713](triaged/CVE-2026-144713/vex.json) | Not Affected | This affects programs that map Kerberos users to local accounts. The agent does not. |
| [CVE-2026-144714](triaged/CVE-2026-144714/vex.json) | Not Affected | This affects the Kerberos server (KDC), which is not in the image. |
| [CVE-2026-144715](triaged/CVE-2026-144715/vex.json) | Not Affected | This affects the Kerberos administration server (kadmind), which is not in the image. |
| [CVE-2026-146837](triaged/CVE-2026-146837/vex.json) | Not Affected | This affects programs that call the catopen function in glibc. Neither the agent nor any other file in the image calls it. |
| [CVE-2026-146838](triaged/CVE-2026-146838/vex.json) | Not Affected | This affects programs that run in a locale with the CP1255 or CP1258 character set. The image does not contain such a locale. |
| [CVE-2026-154195](triaged/CVE-2026-154195/vex.json) | Not Affected | This affects opening LUKS encrypted volumes with cryptsetup. The agent never opens encrypted volumes and the image has no cryptsetup command. The slim image does not contain cryptsetup. |
| [CVE-2026-154197](triaged/CVE-2026-154197/vex.json) | Not Affected | This affects opening LUKS encrypted volumes with cryptsetup. The agent never opens encrypted volumes and the image has no cryptsetup command. The slim image does not contain cryptsetup. |
| [CVE-2026-154428](triaged/CVE-2026-154428/vex.json) | Affected | Affected only when the git_config input checks out a repository onto a case-insensitive file system. Use trusted repositories and keep config_dir on a case-sensitive file system. No fix yet. |
| [CVE-2026-154739](triaged/CVE-2026-154739/vex.json) | Not Affected | This affects the full-text search (FTS5) module of SQLite. The agent uses its own copy of SQLite, built without FTS5, and does not load the system SQLite library. |
| [CVE-2026-154740](triaged/CVE-2026-154740/vex.json) | Not Affected | This affects the full-text search (FTS5) module of SQLite. The agent uses its own copy of SQLite, built without FTS5, and does not load the system SQLite library. |
| [CVE-2026-18924](triaged/CVE-2026-18924/vex.json) | Not Affected | This affects applications that accept HTTP/2 server push in libcurl. Fluent Bit and the agent do not turn on server push. |
| [CVE-2026-19931](triaged/CVE-2026-19931/vex.json) | Not Affected | This affects Negotiate authentication in curl. Fluent Bit and the agent use libcurl only to fetch Kafka OAuth tokens, and do not turn on Negotiate. |
| [CVE-2026-40355](triaged/CVE-2026-40355/vex.json) | Not Affected | This affects servers that accept Kerberos logins. The agent does not accept Kerberos logins. |
| [CVE-2026-40356](triaged/CVE-2026-40356/vex.json) | Not Affected | This affects servers that accept Kerberos logins. The agent does not accept Kerberos logins. |
| [CVE-2026-76641](triaged/CVE-2026-76641/vex.json) | Not Affected | The agent does not load or call Expat. It is in the image only as a dependency of D-Bus, which the agent does not start. |
| [CVE-2026-80229](triaged/CVE-2026-80229/vex.json) | Not Affected | This affects applications that load an OpenSSL provider through libcurl. The agent does not. |
| [CVE-2026-80230](triaged/CVE-2026-80230/vex.json) | Not Affected | This affects applications that use public key pinning in libcurl with certificate checks turned off. The agent does neither. |
| [CVE-2026-80255](triaged/CVE-2026-80255/vex.json) | Not Affected | This affects cookie handling in curl. The agent does not turn on cookies in libcurl. |
| [CVE-2026-82209](triaged/CVE-2026-82209/vex.json) | Not Affected | This affects cookie handling in curl. The agent does not turn on cookies in libcurl. |
| [CVE-2026-86409](triaged/CVE-2026-86409/vex.json) | Not Affected | This affects applications that use AWS SigV4 signing in libcurl. The agent does not use libcurl to sign requests. |
| [CVE-2026-86410](triaged/CVE-2026-86410/vex.json) | Not Affected | This affects only the curl command, not libcurl. The agent does not run the curl command. |
| [CVE-2026-86414](triaged/CVE-2026-86414/vex.json) | Under Investigation | No additional information provided. |
| [CVE-2026-87862](triaged/CVE-2026-87862/vex.json) | Not Affected | This affects the HSTS (HTTP Strict Transport Security) cache in curl. The agent does not turn it on. |
| [CVE-2026-87863](triaged/CVE-2026-87863/vex.json) | Not Affected | This affects the HSTS (HTTP Strict Transport Security) cache in curl. The agent does not turn it on. |
| [CVE-2026-87864](triaged/CVE-2026-87864/vex.json) | Not Affected | This affects IMAP uploads in curl. The agent allows libcurl to use only HTTP and HTTPS. |
| [CVE-2026-87865](triaged/CVE-2026-87865/vex.json) | Not Affected | This affects SFTP and SCP transfers in curl. The agent allows libcurl to use only HTTP and HTTPS. |
| [CVE-2026-8926](triaged/CVE-2026-8926/vex.json) | Not Affected | This affects curl when it reads passwords from a .netrc file. Fluent Bit and the agent do not turn on .netrc support. |
| [CVE-2026-8932](triaged/CVE-2026-8932/vex.json) | Not Affected | This affects applications that change the client certificate settings between libcurl requests. The agent does not set client certificates in libcurl. |
| [CVE-2026-9079](triaged/CVE-2026-9079/vex.json) | Not Affected | This affects applications that clear proxy credentials on a libcurl handle and then reuse it. Fluent Bit and the agent do not set or clear proxy credentials in libcurl. |
| [CVE-2026-9080](triaged/CVE-2026-9080/vex.json) | Not Affected | This affects applications that pause transfers in the event-based libcurl interface. The agent does not use that interface. |
| [CVE-2026-92386](triaged/CVE-2026-92386/vex.json) | Not Affected | This affects cookie handling in curl. The agent does not turn on cookies in libcurl. |
| [CVE-2026-92387](triaged/CVE-2026-92387/vex.json) | Not Affected | This affects FTP, IMAP, POP3 and SMTP transfers in curl. The agent allows libcurl to use only HTTP and HTTPS. |
| [CVE-2026-92388](triaged/CVE-2026-92388/vex.json) | Not Affected | This affects FTP wildcard downloads in libcurl. Fluent Bit and the agent allow libcurl to use only HTTP and HTTPS. |
| [CVE-2026-92389](triaged/CVE-2026-92389/vex.json) | Not Affected | This affects TFTP transfers in curl. The agent allows libcurl to use only HTTP and HTTPS. |
| [CVE-2026-92390](triaged/CVE-2026-92390/vex.json) | Not Affected | This affects only the curl command, not libcurl. The agent does not run the curl command. |
| [CVE-2026-92391](triaged/CVE-2026-92391/vex.json) | Not Affected | This affects applications that build multipart messages with libcurl. The agent does not. |
| [CVE-2026-94266](triaged/CVE-2026-94266/vex.json) | Not Affected | This affects curl when it reads passwords from a .netrc file. The agent does not turn on .netrc support. |
| [CVE-2026-9545](triaged/CVE-2026-9545/vex.json) | Not Affected | This affects HTTP/3 in curl built with the ngtcp2 library. The curl library in the image does not use ngtcp2. |
| [CVE-2026-95619](triaged/CVE-2026-95619/vex.json) | Not Affected | This needs a request for an extremely large amount of aligned memory. In the agent, only RocksDB makes such requests, and their sizes do not come from the data it processes. |
