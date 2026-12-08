# Antigravity Installer

A secure, robust, and native installation script for Antigravity 2.0 on Linux. This installer supports installing both the standalone **Antigravity IDE** and the **Antigravity Agent**, with automated desktop integration and version management.

## Features

- 🚀 **Automated Version Detection**: Automatically queries Google servers to pull the absolute latest stable release (with a bundled offline fallback).
- 🔄 **Unified Installation Modes**: Install the IDE, the Agent, or both sequentially using an interactive menu or command-line flags.
- 🐧 **Native Desktop Integration**: Automatically generates `.desktop` shortcuts and handles Wayland window rendering flags out of the box.
- 🧹 **Clean Uninstallation**: The bundled `uninstall.sh` lets you surgically remove the IDE, the Agent, or cleanly wipe both from your system.
- 🛡️ **Flexible Scope**: Install system-wide via `sudo` (`/opt`) or to user-space (`~/.local`) without requiring root privileges.

## Usage

You can run the installer interactively. 

**One-liner (No clone required):**
```bash
bash <(curl -fsSL https://raw.githubusercontent.com/solder3t/antigravity-installer/main/install.sh)
```

**Using the website shortcut (recommended):**
```bash
curl -fsSL https://solder3t.github.io/antigravity-installer | bash
```

*(Note: To pass arguments when piping to `sh`, you must use `sh -s --`. For example: `curl -fsSL ... | sh -s -- --force`)*

**Local script:**
```bash
./install.sh
```

Or you can use command-line flags to automate the installation:

```bash
# Install the IDE only
./install.sh --mode ide

# Install the Agent only
./install.sh --mode agent

# Install both the IDE and the Agent sequentially
./install.sh --mode both

# Install both the IDE and the Agent using native distro packages (.deb/.rpm/.pkg.tar.zst)
./install.sh --mode both --native

# Install to user-space (no root required)
./install.sh --mode both --user

# Force offline mode (skip version auto-detection)
./install.sh --mode ide --offline
```

### Options

| Flag | Description |
| :--- | :--- |
| `--mode <ide\|agent\|both>` | Choose target application variant. |
| `--native` | Install native distro package (`.deb`, `.rpm`, or `.pkg.tar.zst`) from GitHub Releases (`x86_64`, system scope). |
| `--tarball` | Install directly from the upstream tarball (default). |
| `--user` | Install to user space (`~/.local`) without requiring root privileges. |
| `--url <url>` | Override the default download URL with a custom tarball link. |
| `--offline` | Skip the version feed check and use the bundled fallback version. |
| `--dry-run` | Perform pre-flight checks and package download only. No files written. |
| `-f, --force` | Force reinstall even if already up to date. |
| `--check-update` | Check if an update is available for the currently installed version. |
| `-y, --yes` | Automatic yes to prompts (bypass confirmation). |

## Uninstallation

To cleanly remove Antigravity from your system, use the uninstaller:

```bash
./uninstall.sh
```

You can also pass flags directly:
```bash
# Remove IDE only
./uninstall.sh --ide

# Remove Agent only
./uninstall.sh --agent

# Completely remove both
./uninstall.sh --both
```

## Package Building

If you prefer to distribute static, offline packages instead of using the bash installer, you can use the bundled `build.sh` script to generate native `.deb`, `.rpm`, and Arch Linux (`.pkg.tar.zst`) packages for both the IDE and the Agent.

```bash
# Build DEB packages (requires dpkg-deb)
./build.sh deb

# Build RPM packages (requires spectool and rpkg)
./build.sh rpm

# Build Arch Linux packages (requires makepkg, run as non-root)
./build.sh arch

# Build DEB, RPM, and Arch packages
./build.sh all
```

The script will dynamically fetch the latest release versions from Google, download the binaries, and inject them into standard Linux packages outputted to `~/rpkg` (or the directory specified by the `OUTDIR` environment variable).

### Pre-built Packages & Automated Releases

Pre-built `.deb`, `.rpm`, and `.pkg.tar.zst` packages can be downloaded from the [Releases](https://github.com/solder3t/antigravity-installer/releases) tab or generated via the **Release Packages** GitHub Actions workflow (`.github/workflows/release.yml`):

- **Automatic**: Publishing a GitHub Release automatically builds `.deb`, `.rpm`, and `.pkg.tar.zst` packages and attaches them as release assets.
- **Manual (`workflow_dispatch`)**: Trigger **Actions → Release Packages → Run workflow** to build all three package formats as workflow artifacts, with options to publish directly to the **Releases** tab (`publish_release`), specify a `tag_name` (defaults to the resolved package versions), or mark the release as `draft` or `prerelease`.

## Troubleshooting

- **Permissions**: If the scripts are not executable, run `chmod +x install.sh uninstall.sh`.
- **Dock Grouping**: The installer assigns unique window classes (`AntigravityIDE` and `Antigravity`) to ensure your dock correctly separates the two applications.

## Credits

This installer adapts logic and templates from the [Antigravity 2 Fedora Installer](https://github.com/jrobertogarcia/antigravity-2-fedora-installer) by [jrobertogarcia](https://github.com/jrobertogarcia). Thank you for the foundational inspiration!

## License

This project (the installer utility) is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

> **Note**: The upstream Antigravity 2.0 binaries packaged and downloaded by this utility are proprietary and subject to the [Google Terms of Service](https://policies.google.com/terms) and any applicable Antigravity specific end-user license agreements.
