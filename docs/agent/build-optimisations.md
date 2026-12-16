# Build Optimisations

This page explains how the Telemetry Forge Agent is built, and how its size compares with open source Fluent Bit.

??? info "Acronyms used on this page"
    - `IPO/LTO`: Interprocedural Optimisation / Link Time Optimisation
    - `FLB`: Fluent Bit build option prefix
    - `MB`: Megabyte
    - `OSS`: Open Source Software
    - `UBI`: Universal Base Image
    - `WASM`: WebAssembly

## Optimisation Techniques

### 1. Strategic Plugin Selection

18 plugins that upstream enables are disabled by default to reduce binary size and attack surface. See [Security Documentation](./security.md#attack-surface-reduction) for the complete list of disabled plugins.

### 2. Compiler Optimisations

- **Size-optimised compilation** (`-Os`) - Optimises for size over speed
- **Function/data sections** (`-ffunction-sections -fdata-sections`) - Enables granular dead code elimination
- **Dead code elimination** - Platform-specific:
  - Linux: `-Wl,--gc-sections`
  - macOS: `-Wl,-dead_strip`
- **Interprocedural optimisation** (IPO/LTO) - Cross-function optimisation and inlining

### 3. Build System Configuration

- **Static binary preferred** - `FLB_SHARED_LIB=OFF` eliminates shared library dependencies
- **Disabled development features**:
  - Examples (`FLB_EXAMPLES=OFF`)
  - Stream processor (`FLB_STREAM_PROCESSOR=OFF`)
  - WASM runtime
  - Zig integration (`FLB_ZIG=OFF`)
  - Go plugin support (`FLB_PROXY_GO=OFF`)
  - Debug chunk tracing

### 4. Docker Optimisations

- Multi-stage builds, so compilers and build tools are not in the final image
- Binary stripping after compilation (`strip bin/fluent-bit`)
- A distroless, Debian-based `-slim` image with no shell or package manager

### 5. Platform-Specific Fixes

#### macOS ARM64 LuaJIT Fix

Addresses buildvm crashes on Apple Silicon by isolating LuaJIT compilation from global optimisation flags:

```cmake
# Save and clear optimisation flags for LuaJIT
set(SAVED_CMAKE_C_FLAGS "${CMAKE_C_FLAGS}")
set(CMAKE_C_FLAGS "")
set(BUILDVM_COMPILER_FLAGS "-O0")
add_subdirectory("lib/luajit-cmake")
# Restore flags after LuaJIT build
set(CMAKE_C_FLAGS "${SAVED_CMAKE_C_FLAGS}")
```

## Image size

| Image | Uncompressed | Compressed download |
| ----- | ------------ | ------------------- |
| `ghcr.io/telemetryforge/agent:26.12.3-slim` (Debian-based, distroless) | 71 MB | 29 MB |
| `ghcr.io/fluent/fluent-bit:4.2.4` (upstream, same Fluent Bit version) | 115 MB | 48 MB |
| `ghcr.io/telemetryforge/agent:26.12.3` (UBI-based) | 232 MB | 92 MB |

The `-slim` image is 38% smaller than the matching upstream image. The UBI image is about twice the size of the upstream image, because it includes the Red Hat base system. Choose it if you need a Red Hat certified base.

Measured on 16 December 2026 for `linux/amd64` with Docker 29.10 and the `overlay2` storage driver. 1 MB is 1,000,000 bytes. To repeat the uncompressed measurement:

```bash
for image in \
  ghcr.io/telemetryforge/agent:26.12.3-slim \
  ghcr.io/fluent/fluent-bit:4.2.4 \
  ghcr.io/telemetryforge/agent:26.12.3
do
  docker pull --quiet --platform linux/amd64 "$image"
  docker image inspect --format '{{.Size}}' "$image"
done
```

The compressed size is the sum of the layer sizes in the image manifest:

```bash
docker manifest inspect --verbose ghcr.io/telemetryforge/agent:26.12.3-slim |
  jq '.[] | select(.Descriptor.platform.architecture == "amd64")
      | [(.OCIManifest // .SchemaV2Manifest).layers[].size] | add'
```

Docker installations that use the containerd image store report sizes differently.

## Trade-offs

### Functionality vs Size

- Disabled plugins must be explicitly enabled if needed
- Vendor-specific integrations require recompilation

### Performance Considerations

- `-Os` optimises for size, so some code may run slower than with `-O2`
- IPO/LTO increases build time
- Static linking increases binary size but simplifies deployment

### Security Benefits

- Reduced attack surface from disabled plugins
- Smaller codebase easier to audit
- Fewer dependencies reduce supply chain risks

## Enabling Disabled Plugins

If you need plugins that are disabled by default, you can:

1. **Request a custom build** from our commercial support with specific plugins enabled
2. **Use OSS Fluent Bit** if vendor-specific plugins are required
3. **Build from source** with your required configuration

