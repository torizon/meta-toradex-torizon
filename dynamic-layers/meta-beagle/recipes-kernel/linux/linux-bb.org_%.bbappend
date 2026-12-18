require recipes-kernel/linux/linux-torizon.inc

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "\
    file://drm.cfg \
    file://CVE-2026-43284.patch \
"
KERNEL_CONFIG_FRAGMENTS += "${WORKDIR}/drm.cfg"

CVE_STATUS[CVE-2026-31431] = "backported-patch: Fixed in the BeagleBoard v6.12.57-ti-arm64-r64 kernel"
CVE_STATUS[CVE-2026-43284] = "fixed-version: Patch from https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/patch/?id=50ed1e7873100f77abad20fd31c51029bc49cd03"
