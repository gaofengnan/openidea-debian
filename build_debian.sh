#!/bin/bash
# Builds the open-idea .deb (OpenIDEA) for one or all architectures by
# repackaging upstream's own .deb, after checking upstream's signature on it.

openidea_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$openidea_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <openidea_version> <build_version> [architecture]"
    echo "Example: $0 0.1.57 1 arm64"
    echo "Example: $0 0.1.57 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, all"
    exit 1
fi

# Upstream signs every release asset with its Tauri updater key (minisign).
# This is the public key from upstream's src-tauri/tauri.conf.json
# (plugins.updater.pubkey, key id 1B9E41AE9F876B6D). A download that doesn't
# verify against it is never packaged; if upstream rotates the key, the build
# fails here and the new key has to be checked and pinned by hand.
UPSTREAM_MINISIGN_KEY="RWRta4efrkGeG3gDRTGihQWMgPfjld71hicOQ0lFb4r8qdTjADrnC0jA"

# Runtime dependencies, measured on upstream's binaries (readelf -d, objdump -T):
# glibc 2.34 on both architectures, so every suite takes both. The bundled
# GStreamer plugin (usr/lib/OpenIDEA/gstreamer-1.0) links libgstreamer/libgstbase.
OPENIDEA_DEPENDS="libc6 (>= 2.34), libgcc-s1, libwebkit2gtk-4.1-0, libjavascriptcoregtk-4.1-0, libsoup-3.0-0, libgtk-3-0t64 | libgtk-3-0, libglib2.0-0t64 | libglib2.0-0, libgdk-pixbuf-2.0-0 | libgdk-pixbuf2.0-0, libcairo2, libdbus-1-3, libwayland-client0, libgstreamer1.0-0"

if ! command -v minisign >/dev/null 2>&1; then
    echo "❌ minisign is required to verify upstream's signature (apt install minisign)"
    exit 1
fi

# Function to map Debian architecture to the upstream .deb asset name
get_openidea_release() {
    local arch=$1
    case "$arch" in
        "amd64"|"arm64")
            echo "OpenIDEA_${openidea_VERSION}_${arch}"
            ;;
        *)
            echo ""
            ;;
    esac
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local openidea_release

    openidea_release=$(get_openidea_release "$build_arch")
    if [ -z "$openidea_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $openidea_release"

    # Clean up any previous builds for this architecture
    rm -rf "$openidea_release" || true
    rm -f "${openidea_release}.deb" "${openidea_release}.deb.sig" "${openidea_release}.deb.minisig" || true

    # Download upstream's .deb and its signature for this architecture
    local base="https://github.com/l0ng-ai/openidea/releases/download/v${openidea_VERSION}"
    if ! wget -q "${base}/${openidea_release}.deb" || ! wget -q "${base}/${openidea_release}.deb.sig"; then
        echo "❌ Failed to download OpenIDEA .deb or its signature for $build_arch"
        return 1
    fi

    # Tauri's .sig is a base64-encoded minisign signature
    if ! base64 -d "${openidea_release}.deb.sig" > "${openidea_release}.deb.minisig" \
        || ! minisign -V -P "$UPSTREAM_MINISIGN_KEY" -x "${openidea_release}.deb.minisig" -m "${openidea_release}.deb"; then
        echo "❌ ${openidea_release}.deb does not verify against upstream's signing key"
        return 1
    fi
    rm -f "${openidea_release}.deb.sig" "${openidea_release}.deb.minisig"

    # Unpack only the payload; the control data (and its Depends) is replaced by ours
    if ! dpkg-deb -x "${openidea_release}.deb" "$openidea_release"; then
        echo "❌ Failed to extract OpenIDEA .deb for $build_arch"
        return 1
    fi

    rm -f "${openidea_release}.deb"

    if [ ! -f "$openidea_release/usr/bin/openidea" ] || [ ! -f "$openidea_release/usr/share/applications/OpenIDEA.desktop" ]; then
        echo "❌ Unexpected package layout: $openidea_release/usr/bin/openidea or OpenIDEA.desktop not found"
        return 1
    fi

    # One package for every suite, versioned <ver>-<build>~gaofn: the ~ keeps
    # it below a distro's own build of the same version.
    FULL_VERSION="$openidea_VERSION-${BUILD_VERSION}~gaofn_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "openidea-$build_arch" \
        --build-arg openidea_VERSION="$openidea_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg OPENIDEA_RELEASE="$openidea_release" \
        --build-arg OPENIDEA_DEPENDS="$OPENIDEA_DEPENDS"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "openidea-$build_arch")"
    if ! docker cp "$id:/open-idea_$FULL_VERSION.deb" - > "./open-idea_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./open-idea_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directory
    rm -rf "$openidea_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building open-idea $openidea_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # All supported architectures (upstream publishes amd64 and arm64 .debs only)
    ARCHITECTURES=("amd64" "arm64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la open-idea_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
