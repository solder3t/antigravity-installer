# Disable debug packages — we're repackaging precompiled upstream binaries
%global debug_package %{nil}
%undefine __brp_check_rpaths

%global __provides_exclude_from ^/opt/antigravity-Linux/.*\.so.*$
%global __requires_exclude_from ^/opt/antigravity-Linux/.*\.so.*$
%global __requires_exclude ^(libstdc\+\+\.so\.6.*|libgcc_s\.so\.1.*|/usr/bin/python3)

Name:           antigravity-agent
Version:        __VERSION__
Release:        1%{?dist}
Summary:        Antigravity 2.0 Agent

License:        Proprietary (Google Terms of Service)
URL:            https://google.com
ExclusiveArch:  x86_64

Source0:        __URL_X64__
Source1:        antigravity-agent.desktop
Source2:        antigravity.png

BuildRequires:  tar
BuildRequires:  gzip

Requires:       liberation-fonts
Requires:       libX11
Requires:       libXext
Requires:       libXrender
Requires:       libXtst
Requires:       libXi
Requires:       freetype
Requires:       fontconfig

%description
Antigravity 2.0 Agent is a background agent and hub for modern agentic workflows.
This package repackages the upstream precompiled binaries for Fedora.

%prep
%setup -c -T
tar -xzf %{SOURCE0}

%build
# Repackaging precompiled upstream binaries

%install
mkdir -p %{buildroot}/opt
# Find the extracted directory name and move it
EXTRACTED_DIR=$(find . -maxdepth 1 -mindepth 1 -type d | head -n 1)
mv "$EXTRACTED_DIR" %{buildroot}/opt/antigravity-Linux

# Wrapper script
mkdir -p %{buildroot}%{_bindir}
cat << 'EOF' > %{buildroot}%{_bindir}/antigravity
#!/usr/bin/env bash
# Apply Wayland and GPU acceleration optimizations
EXTRA_ARGS=()
if [[ "$XDG_SESSION_TYPE" == "wayland" ]]; then
    EXTRA_ARGS=(
        "--ozone-platform-hint=wayland"
        "--enable-features=WaylandWindowDecorations,CanvasOopRasterization"
        "--enable-gpu-rasterization"
        "--enable-zero-copy"
    )
fi
APP_BIN="/opt/antigravity-Linux/antigravity"
if [[ ! -x "$APP_BIN" && -x "/opt/antigravity-Linux/antigravity-app" ]]; then
    APP_BIN="/opt/antigravity-Linux/antigravity-app"
fi
exec "$APP_BIN" "${EXTRA_ARGS[@]}" "$@"
EOF
chmod +x %{buildroot}%{_bindir}/antigravity

# Install desktop entry
mkdir -p %{buildroot}%{_datadir}/applications
install -m 644 %{SOURCE1} %{buildroot}%{_datadir}/applications/antigravity-app.desktop

# Icons
mkdir -p %{buildroot}%{_datadir}/pixmaps
install -m 644 %{SOURCE2} %{buildroot}%{_datadir}/pixmaps/antigravity.png

%post
/usr/bin/update-desktop-database &>/dev/null || :

%postun
/usr/bin/update-desktop-database &>/dev/null || :

%files
/opt/antigravity-Linux/
%{_bindir}/antigravity
%{_datadir}/applications/antigravity-app.desktop
%{_datadir}/pixmaps/antigravity.png

%changelog
* Tue Aug 11 2026 Maintainer <maintainer@example.com>
- Automated package build
