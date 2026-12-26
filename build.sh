#!/usr/bin/env bash
set -euo pipefail

# ANSI color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

OUTDIR="${OUTDIR:-$HOME/rpkg}"

FALLBACK_VERSION_IDE="2.10.0"
FALLBACK_VERSION_AGENT="2.43.1"

FALLBACK_URL_IDE_X64="https://edgedl.me.gvt1.com/edgedl/release2/j0qc3/antigravity/stable/2.10.0-5643617398816768/linux-x64/Antigravity%20IDE.tar.gz"
FALLBACK_URL_AGENT_X64="https://storage.googleapis.com/antigravity-public/antigravity-hub/2.43.1-4643048328658944/linux-x64/Antigravity.tar.gz"

RESOLVED_VERSION_IDE=""
RESOLVED_URL_IDE_X64=""

RESOLVED_VERSION_AGENT=""
RESOLVED_URL_AGENT_X64=""

fetch_release_fields() {
    local feed_url="$1"
    local json
    json=$(curl -fsSL --max-time 5 "$feed_url" 2>/dev/null) || true
    if [[ -n "$json" ]] && command -v python3 &>/dev/null; then
        echo "$json" | python3 -c "import sys, json; data=json.load(sys.stdin); item=data[0] if isinstance(data, list) and data else {}; print(item.get('version', '')); print(item.get('execution_id', ''))" 2>/dev/null || true
    fi
}

# ── Version Auto-Detection ──────────────────────────────────────────────────
resolve_latest_version() {
    local ide_feed_url="https://antigravity-ide-auto-updater-974169037036.us-central1.run.app/releases"
    local agent_feed_url="https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/releases"
    echo -e "${YELLOW}Checking for the latest stable releases...${NC}"

    local ide_parsed ide_ver ide_exec
    ide_parsed=$(fetch_release_fields "$ide_feed_url")
    ide_ver=$(echo "$ide_parsed" | sed -n '1p')
    ide_exec=$(echo "$ide_parsed" | sed -n '2p')
    if [[ -n "$ide_ver" && -n "$ide_exec" ]]; then
        RESOLVED_VERSION_IDE="$ide_ver"
        RESOLVED_URL_IDE_X64="https://edgedl.me.gvt1.com/edgedl/release2/j0qc3/antigravity/stable/${ide_ver}-${ide_exec}/linux-x64/Antigravity%20IDE.tar.gz"
    fi

    local agent_parsed agent_ver agent_exec
    agent_parsed=$(fetch_release_fields "$agent_feed_url")
    agent_ver=$(echo "$agent_parsed" | sed -n '1p')
    agent_exec=$(echo "$agent_parsed" | sed -n '2p')
    if [[ -n "$agent_ver" && -n "$agent_exec" ]]; then
        RESOLVED_VERSION_AGENT="$agent_ver"
        RESOLVED_URL_AGENT_X64="https://storage.googleapis.com/antigravity-public/antigravity-hub/${agent_ver}-${agent_exec}/linux-x64/Antigravity.tar.gz"
    fi

    # Fallbacks for IDE
    if [[ -z "$RESOLVED_VERSION_IDE" || -z "$RESOLVED_URL_IDE_X64" ]]; then
        echo -e "${YELLOW}Warning: Could not resolve IDE from feed. Using fallback.${NC}"
        RESOLVED_VERSION_IDE="$FALLBACK_VERSION_IDE"
        RESOLVED_URL_IDE_X64="$FALLBACK_URL_IDE_X64"
    fi

    # Fallbacks for Agent
    if [[ -z "$RESOLVED_VERSION_AGENT" || -z "$RESOLVED_URL_AGENT_X64" ]]; then
        echo -e "${YELLOW}Warning: Could not resolve Agent from feed. Using fallback.${NC}"
        RESOLVED_VERSION_AGENT="$FALLBACK_VERSION_AGENT"
        RESOLVED_URL_AGENT_X64="$FALLBACK_URL_AGENT_X64"
    fi

    echo -e "${GREEN}✓ Resolved IDE to v${RESOLVED_VERSION_IDE}${NC}"
    echo -e "${GREEN}✓ Resolved Agent to v${RESOLVED_VERSION_AGENT}${NC}"
}

# ── Shared Packaging Helpers ──────────────────────────────────────────────────
set_mode_metadata() {
    local mode="$1"
    if [[ "$mode" == "ide" ]]; then
        EXT_DIR_TARGET="antigravity-ide-Linux"
        PKG_NAME="antigravity-ide"
        TARGET_BIN="antigravity-ide"
        DESKTOP_ID="antigravity-ide"
        APP_NAME="Antigravity 2.0 IDE"
        APP_COMMENT="Experience liftoff (v2.0 Standalone IDE)"
        WM_CLASS="AntigravityIDE"
        ICON_NAME="antigravity-ide"
    else
        EXT_DIR_TARGET="antigravity-Linux"
        PKG_NAME="antigravity-agent"
        TARGET_BIN="antigravity"
        DESKTOP_ID="antigravity-app"
        APP_NAME="Antigravity 2.0 Agent"
        APP_COMMENT="Experience liftoff (v2.0 Agent)"
        WM_CLASS="Antigravity"
        ICON_NAME="antigravity"
    fi
}

write_launcher_wrapper() {
    local dest_path="$1"
    local ext_dir_target="$2"
    local target_bin="$3"

    cat > "$dest_path" <<WRAPPER
#!/usr/bin/env bash
EXTRA_ARGS=()
if [[ "\$XDG_SESSION_TYPE" == "wayland" ]]; then
    EXTRA_ARGS=(
        "--ozone-platform-hint=wayland"
        "--enable-features=WaylandWindowDecorations,CanvasOopRasterization"
        "--enable-gpu-rasterization"
        "--enable-zero-copy"
    )
fi
APP_BIN="/opt/$ext_dir_target/$target_bin"
if [[ ! -x "\$APP_BIN" && -x "/opt/$ext_dir_target/${target_bin}-app" ]]; then
    APP_BIN="/opt/$ext_dir_target/${target_bin}-app"
fi
exec "\$APP_BIN" "\${EXTRA_ARGS[@]}" "\$@"
WRAPPER
    chmod 755 "$dest_path"
}

write_desktop_entry() {
    local dest_path="$1"
    local app_name="$2"
    local app_comment="$3"
    local target_bin="$4"
    local wm_class="$5"
    local include_generic_name="${6:-false}"
    local icon_name="${7:-antigravity}"

    {
        echo "[Desktop Entry]"
        echo "Version=1.0"
        echo "Type=Application"
        echo "Name=$app_name"
        echo "Comment=$app_comment"
        if [[ "$include_generic_name" == "true" ]]; then
            echo "GenericName=IDE"
        fi
        echo "Exec=/usr/bin/$target_bin --new-window %F"
        echo "Icon=$icon_name"
        echo "Terminal=false"
        echo "Categories=Development;IDE;"
        echo "StartupNotify=true"
        echo "StartupWMClass=$wm_class"
    } > "$dest_path"
}

# ── Build RPM ───────────────────────────────────────────────────────────────
build_rpm() {
    local mode="$1"
    local version="$2"
    local dl_url="$3"
    
    local spec_file="antigravity-${mode}.spec"

    echo -e "\n${BLUE}${BOLD}=== Building RPM Package ($mode) ===${NC}"

    for tool in spectool rpkg; do
        if ! command -v "$tool" &>/dev/null; then
            echo -e "${RED}Error: Required packaging utility '${tool}' is missing.${NC}" >&2
            exit 1
        fi
    done

    # Generate Desktop file required by RPM
    set_mode_metadata "$mode"
    write_desktop_entry "$PKG_NAME.desktop" "$APP_NAME" "$APP_COMMENT" "$TARGET_BIN" "$WM_CLASS" "false" "$ICON_NAME"

    # Ensure spec file is aligned with current version and URL
    sed -i "s|^Version:.*|Version:        ${version}|" "$spec_file"
    sed -i "s|^Source0:.*|Source0:        ${dl_url}|" "$spec_file"

    echo "Downloading sources for $mode..."
    spectool -gS "$spec_file"

    echo "Building RPM package..."
    rpkg local --outdir "$OUTDIR" --spec "$spec_file"

    echo -e "${GREEN}✓ RPM package built successfully in ${OUTDIR}${NC}"
}

# ── Build DEB ───────────────────────────────────────────────────────────────
build_deb() {
    local mode="$1"
    local version="$2"
    local dl_url="$3"

    echo -e "\n${BLUE}${BOLD}=== Building DEB Package ($mode) ===${NC}"

    if ! command -v dpkg-deb &>/dev/null; then
        echo -e "${RED}Error: Required utility 'dpkg-deb' is missing.${NC}" >&2
        exit 1
    fi

    local stage_dir
    stage_dir=$(mktemp -d -t "antigravity-${mode}-deb-XXXXXX")
    # Cleanup trap handles removing the current staging directory
    trap 'rm -rf "${stage_dir:-}"' EXIT INT TERM

    # Mode specifics
    set_mode_metadata "$mode"
    local install_dir bin_dir desktop_dir pixmap_dir control_dir
    install_dir="$stage_dir/opt/$EXT_DIR_TARGET"
    bin_dir="$stage_dir/usr/bin"
    desktop_dir="$stage_dir/usr/share/applications"
    pixmap_dir="$stage_dir/usr/share/pixmaps"
    control_dir="$stage_dir/DEBIAN"

    mkdir -p "$install_dir" "$bin_dir" "$desktop_dir" "$pixmap_dir" "$control_dir"

    # We determine the filename from the URL
    local tarball
    tarball=$(basename "${dl_url%%\?*}")

    if [[ ! -f "$tarball" ]]; then
        echo "Downloading $mode package..."
        curl -fL --progress-bar -o "$tarball" "$dl_url"
    else
        echo "Using existing local package: $tarball"
    fi

    echo "Extracting to staging area..."
    tar -xzf "$tarball" -C "$stage_dir/opt"

    # Because extraction folder names can vary, we rename the first directory found inside /opt
    local ext_dir
    ext_dir=$(find "$stage_dir/opt" -maxdepth 1 -mindepth 1 -type d | head -n 1)
    if [[ -n "$ext_dir" && "$ext_dir" != "$install_dir" ]]; then
        mv "$ext_dir" "$install_dir"
    fi

    echo "Creating launcher wrapper..."
    write_launcher_wrapper "$bin_dir/$TARGET_BIN" "$EXT_DIR_TARGET" "$TARGET_BIN"

    echo "Configuring desktop integration..."
    write_desktop_entry "$desktop_dir/$DESKTOP_ID.desktop" "$APP_NAME" "$APP_COMMENT" "$TARGET_BIN" "$WM_CLASS" "true" "$ICON_NAME"
    chmod 644 "$desktop_dir/$DESKTOP_ID.desktop"

    echo "Copying icon..."
    cp antigravity.png "$pixmap_dir/${ICON_NAME}.png"

    echo "Writing package control file..."
    cat > "$control_dir/control" <<CONTROL
Package: $PKG_NAME
Version: ${version}
Section: devel
Priority: optional
Architecture: amd64
Maintainer: solder3t <solder3t@users.noreply.github.com>
Description: $APP_COMMENT
 Repackaged precompiled upstream binaries for $APP_NAME.
Depends: tar, gzip
CONTROL
    chmod 644 "$control_dir/control"

    echo "Building Debian package for $mode..."
    local deb_name="${PKG_NAME}_${version}-1_amd64.deb"
    dpkg-deb --build "$stage_dir" "$OUTDIR/$deb_name"

    echo -e "${GREEN}✓ Debian package built successfully: $OUTDIR/$deb_name${NC}"
    
    # Remove trap so it doesn't fire when function returns normally
    trap - EXIT INT TERM
    rm -rf "$stage_dir"
}

# ── Build Arch Linux Package ────────────────────────────────────────────────
build_arch() {
    local mode="$1"
    local version="$2"
    local dl_url="$3"

    echo -e "\n${BLUE}${BOLD}=== Building Arch Package ($mode) ===${NC}"

    if ! command -v makepkg &>/dev/null; then
        echo -e "${RED}Error: Required utility 'makepkg' is missing.${NC}" >&2
        exit 1
    fi

    if [[ $EUID -eq 0 ]]; then
        echo -e "${RED}Error: 'makepkg' cannot run as root. Run './build.sh arch' as a non-root user.${NC}" >&2
        exit 1
    fi

    set_mode_metadata "$mode"

    local stage_dir
    stage_dir=$(mktemp -d -t "antigravity-${mode}-arch-XXXXXX")
    trap 'rm -rf "${stage_dir:-}"' EXIT INT TERM

    local tarball
    tarball=$(basename "${dl_url%%\?*}")

    if [[ -f "$tarball" ]]; then
        echo "Using existing local package: $tarball"
        cp "$tarball" "$stage_dir/$tarball"
    else
        echo "Downloading $mode package..."
        curl -fL --progress-bar -o "$stage_dir/$tarball" "$dl_url"
    fi

    write_launcher_wrapper "$stage_dir/$TARGET_BIN" "$EXT_DIR_TARGET" "$TARGET_BIN"
    write_desktop_entry "$stage_dir/$DESKTOP_ID.desktop" "$APP_NAME" "$APP_COMMENT" "$TARGET_BIN" "$WM_CLASS" "true" "$ICON_NAME"
    cp antigravity.png "$stage_dir/antigravity.png"

    local pkgver="${version//-/_}"
    cat > "$stage_dir/PKGBUILD" <<PKGBUILD
pkgname=${PKG_NAME}
pkgver=${pkgver}
pkgrel=1
pkgdesc="${APP_COMMENT}"
arch=('x86_64')
url="https://google.com"
license=('LicenseRef-Proprietary')
depends=('ttf-liberation' 'libx11' 'libxext' 'libxrender' 'libxtst' 'libxi' 'freetype2' 'fontconfig' 'bash')
makedepends=('tar' 'gzip')
options=('!strip' '!debug')
PKGEXT='.pkg.tar.zst'
source=("${tarball}" "${TARGET_BIN}" "${DESKTOP_ID}.desktop" "antigravity.png")
noextract=("${tarball}")
sha256sums=('SKIP' 'SKIP' 'SKIP' 'SKIP')

package() {
    mkdir -p "\$pkgdir/opt" "\$pkgdir/usr/bin" "\$pkgdir/usr/share/applications" "\$pkgdir/usr/share/pixmaps"
    mkdir -p "\$srcdir/extracted"
    tar -xzf "\$srcdir/${tarball}" -C "\$srcdir/extracted"

    local ext_dir
    ext_dir=\$(find "\$srcdir/extracted" -maxdepth 1 -mindepth 1 -type d | head -n 1)
    if [[ -n "\$ext_dir" ]]; then
        mv "\$ext_dir" "\$pkgdir/opt/${EXT_DIR_TARGET}"
    fi

    install -m 755 "\$srcdir/${TARGET_BIN}" "\$pkgdir/usr/bin/${TARGET_BIN}"
    install -m 644 "\$srcdir/${DESKTOP_ID}.desktop" "\$pkgdir/usr/share/applications/${DESKTOP_ID}.desktop"
    install -m 644 "\$srcdir/antigravity.png" "\$pkgdir/usr/share/pixmaps/${ICON_NAME}.png"
}
PKGBUILD

    echo "Building Arch Linux package for $mode..."
    (
        cd "$stage_dir"
        PKGDEST="$OUTDIR" makepkg -fd --noconfirm
    )

    echo -e "${GREEN}✓ Arch package built successfully in ${OUTDIR}${NC}"

    trap - EXIT INT TERM
    rm -rf "$stage_dir"
}

# ── Main Entrypoint ──────────────────────────────────────────────────────────
# Parse package format target
TARGET=""
if [[ $# -gt 0 ]]; then
    case "$1" in
        rpm)    TARGET="rpm" ;;
        deb)    TARGET="deb" ;;
        arch)   TARGET="arch" ;;
        all)    TARGET="all" ;;
        -h|--help)
            echo "Usage: $(basename "$0") [rpm | deb | arch | all]"
            exit 0
            ;;
        *)
            echo -e "${RED}Error: Unknown target '$1'. Choose 'rpm', 'deb', 'arch', or 'all'.${NC}" >&2
            exit 1
            ;;
    esac
fi

mkdir -p "$OUTDIR"
OUTDIR="$(cd "$OUTDIR" && pwd)"

# Auto-detect target format based on packaging tools if not specified
if [[ -z "$TARGET" ]]; then
    if command -v rpkg &>/dev/null && command -v spectool &>/dev/null; then
        TARGET="rpm"
    elif command -v dpkg-deb &>/dev/null; then
        TARGET="deb"
    elif command -v makepkg &>/dev/null; then
        TARGET="arch"
    else
        if command -v dnf &>/dev/null; then
            TARGET="rpm"
        elif command -v pacman &>/dev/null; then
            TARGET="arch"
        else
            TARGET="deb"
        fi
    fi
    echo -e "${YELLOW}Auto-detected target format: ${BOLD}${TARGET}${NC}"
fi

resolve_latest_version

if [[ "$TARGET" == "rpm" || "$TARGET" == "all" ]]; then
    build_rpm "ide" "$RESOLVED_VERSION_IDE" "$RESOLVED_URL_IDE_X64"
    build_rpm "agent" "$RESOLVED_VERSION_AGENT" "$RESOLVED_URL_AGENT_X64"
fi

if [[ "$TARGET" == "deb" || "$TARGET" == "all" ]]; then
    build_deb "ide" "$RESOLVED_VERSION_IDE" "$RESOLVED_URL_IDE_X64"
    build_deb "agent" "$RESOLVED_VERSION_AGENT" "$RESOLVED_URL_AGENT_X64"
fi

if [[ "$TARGET" == "arch" || "$TARGET" == "all" ]]; then
    build_arch "ide" "$RESOLVED_VERSION_IDE" "$RESOLVED_URL_IDE_X64"
    build_arch "agent" "$RESOLVED_VERSION_AGENT" "$RESOLVED_URL_AGENT_X64"
fi
