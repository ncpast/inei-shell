#!/bin/sh
# Starts Hyprland. Used by both greetd login paths, so they get the same GPU setup:
#   - autologin: greetd-session.sh (initial_session in /etc/greetd/config.toml)
#   - password login: tuigreet --cmd (default_session in /etc/greetd/config.toml)
#
# In ASUS MUX dGPU mode, Hyprland gets only the NVIDIA card: with the Intel iGPU also visible the
# screen flickers. The card is looked up at every login, so this works on any machine; with no
# NVIDIA card (or no MUX mode) nothing is exported.
#
# `launch-hyprland.sh --print-env` only prints what it would export, without starting Hyprland.

# The NVIDIA card's /dev/dri/by-path/*-card path, found by the kernel driver behind each card.
nvidia_card() {
    for link in /dev/dri/by-path/*-card; do
        [ -e "$link" ] || continue
        card=$(basename "$(readlink -f "$link")")
        driver=$(basename "$(readlink -f "/sys/class/drm/$card/device/driver")")
        if [ "$driver" = nvidia ]; then
            echo "$link"
            return 0
        fi
    done
    return 1
}

if [ "$(supergfxctl -g 2>/dev/null)" = "AsusMuxDgpu" ] && nvidia=$(nvidia_card); then
    # AQ_DRM_DEVICES is a ':'-separated list and by-path names contain ':', so pass the
    # /dev/dri/cardN node it points to. That number can change between boots, but it is looked
    # up fresh at every login.
    export AQ_DRM_DEVICES="$(readlink -f "$nvidia")"
    export LIBVA_DRIVER_NAME=nvidia
    export __GLX_VENDOR_LIBRARY_NAME=nvidia
fi

if [ "${1:-}" = "--print-env" ]; then
    echo "supergfxctl: $(supergfxctl -g 2>/dev/null || echo 'not available')"
    echo "NVIDIA card: ${nvidia:-none (not in MUX mode, or no NVIDIA card)}"
    echo "AQ_DRM_DEVICES=${AQ_DRM_DEVICES:-(not set)}"
    echo "LIBVA_DRIVER_NAME=${LIBVA_DRIVER_NAME:-(not set)}"
    echo "__GLX_VENDOR_LIBRARY_NAME=${__GLX_VENDOR_LIBRARY_NAME:-(not set)}"
    exit 0
fi

exec /usr/bin/start-hyprland "$@"
