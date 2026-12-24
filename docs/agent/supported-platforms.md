# Supported Platforms

Container images are published for `x86_64`, `arm64` and `s390x`. Linux packages are published for `x86_64`. Please [contact us](mailto:info@telemetryforge.io) if you need packages for another architecture.

Releases including binaries can be found or watched here: <https://github.com/telemetryforge/agent>

Packages are available via [https://packages.telemetryforge.io](https://packages.telemetryforge.io/index.html).

Please [contact us](mailto:info@telemetryforge.io) for full details.

??? info "Acronyms used on this page"
    - `AKS`: Azure Kubernetes Service
    - `AWS`: Amazon Web Services
    - `EKS`: Amazon Elastic Kubernetes Service
    - `GKE`: Google Kubernetes Engine
    - `LTS`: Long-Term Support
    - `OS`: Operating System
    - `OSS`: Open Source Software
    - `RHEL`: Red Hat Enterprise Linux
    - `SLES`: SUSE Linux Enterprise Server
    - `SP`: Service Pack
    - `UBI`: Universal Base Image

## Kubernetes versions

We support all mainstream Kubernetes providers including Digital Ocean, Openshift, EKS (AWS), GKE (Google), AKS (Microsoft) and all their supported versions as well.

We test against a matrix of vanilla Kubernetes versions along with the various distributions and configurations required by customers to guarantee the use cases they require are supported.

## Container images

Images are built from our GitHub repository and published to the GitHub Container Registry at `ghcr.io/telemetryforge/agent`:

| Tag | Base | Notes |
| --- | ---- | ----- |
| `<version>` | Red Hat UBI | Includes a shell. Runs as user ID 9876. |
| `<version>-slim` | Debian, distroless | No shell or package manager. Runs as root unless you set another user. |

The UBI image is also listed in the [Red Hat catalogue](https://catalog.redhat.com/software/container-stacks/detail/68cfeb03e65464ef8fd4d608).

We can also publish to Docker Hub, Quay or cloud provider registries yet.

## Native installation

Each release includes packages for these operating systems:

| OS | Versions | Notes |
| -- | -------- | ----- |
| RHEL | 7.x, 8.x, 9.x, 10.x | Uses the CentOS 7 and Alma Linux 8, 9 and 10 packages. |
| CentOS | 6.x, 7.x | |
| Alma Linux | 8, 9, 10 | |
| Rocky Linux | 8, 9, 10 | Uses the Alma Linux packages. |
| SUSE Linux Enterprise Server (SLES) | 15.7 | See the note below for older 15.x versions. |
| Ubuntu LTS | 22.04, 24.04, 26.04 | |
| Debian | 12, 13 | |
| Amazon Linux | 2023 | |
| Windows Server | 2022, 2025 | Also works on the matching desktop versions. 64-bit x86 only. |
| macOS | 15 | Apple silicon only. |

The SLES 15.7 package needs OpenSSL 3.4 or later, so SLES 15 SP6 and openSUSE Leap 15.6 do not get new releases. On those versions, the install script falls back to the generic `suse/15` package, which is only available up to the last release that included it.

We can also build packages for these versions, but they are not part of each release. [Contact us](mailto:info@telemetryforge.io) if you need them:

- CentOS Stream 8, 9 and 10
- Ubuntu 20.04
- Debian 10 and 11
- Mariner 2 and Azure Linux 3
- ARM64 packages for most Linux versions

Part of our support package includes testing against the specific use cases or configurations you may require.

Installation of packages is available via [https://packages.telemetryforge.io](https://packages.telemetryforge.io/index.html).

