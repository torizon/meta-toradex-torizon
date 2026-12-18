require recipes-kernel/linux/linux-torizon.inc

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "\
    file://drm.cfg \
    file://CVE-2026-43284.patch \
"
KERNEL_CONFIG_FRAGMENTS += "${WORKDIR}/drm.cfg"

CVE_STATUS[CVE-2026-31431] = "backported-patch: Fixed in the BeagleBoard v6.12.57-ti-arm64-r64 kernel"
