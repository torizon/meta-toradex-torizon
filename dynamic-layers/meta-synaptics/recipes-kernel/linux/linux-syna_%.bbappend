require recipes-kernel/linux/linux-torizon.inc

FILESEXTRAPATHS:prepend := "${THISDIR}/${BPN}:"

SRC_URI += " \
    file://synaptics-core.cfg \
    file://synaptics-community.cfg \
"

# luna-sl1680.conf adds 'sl1680' to its own MACHINEOVERRIDES, so a
# SRC_URI:append:sl1680 override would also reach Luna. Test MACHINE directly
# to keep these fragments scoped to the SL1680 vendor board only.
SRC_URI:append = "${@bb.utils.contains('MACHINE', 'sl1680', ' file://sl1680-core.cfg file://sl1680-community.cfg', '', d)}"

# SDIO support in the device tree, and kernel configuration fragments, for Luna SL1680
SRC_URI:append:luna-sl1680 = " \
    file://0001-dolphin-rdk.dts-enable-sdio-connection.patch \
    file://luna-sl1680-core.cfg \
    file://luna-sl1680-community.cfg \
    file://0001-dhd_linux-fix-issue-which-freezes-sl1680-chips-board.patch;patchdir=drivers/synaptics \
    file://0001-avio-dhub-ratelimit-the-spurious-interrupt-message.patch;patchdir=drivers/synaptics \
"

# Applies to every Synaptics machine, see do_patch:append below
SRC_URI += "file://0001-drm-syna-allocate-atomic-state-before-registering.patch;patchdir=drivers/synaptics"

# These patches touch drivers/synaptics, which is a nested git repo (it has its
# own .git). kernel-yocto.bbclass's do_patch only understands
# patchdir="kernel-meta" as a special case (see find_patches() in
# kernel-yocto.bbclass) - any other patchdir value, including ours, is silently
# excluded from the applied series instead of being applied or erroring out. The
# patchdir parameter above only serves to keep them out of that automatic series;
# apply them for real here, directly against the nested repo. do_patch can re-run
# without a fresh do_unpack, so skip each one when already applied.
do_patch:append:luna-sl1680() {
    ( cd ${S}/drivers/synaptics && \
      for p in ${WORKDIR}/0001-dhd_linux-fix-issue-which-freezes-sl1680-chips-board.patch \
               ${WORKDIR}/0001-avio-dhub-ratelimit-the-spurious-interrupt-message.patch; do
          git apply --reverse --check $p 2>/dev/null || git apply $p || exit 1
      done )
}

do_patch:append() {
    ( cd ${S}/drivers/synaptics && \
      p=${WORKDIR}/0001-drm-syna-allocate-atomic-state-before-registering.patch && \
      { git apply --reverse --check $p 2>/dev/null || git apply $p; } ) || exit 1
}

# Synaptics kernel recipe is overwriting INITRAMFS_IMAGE
# We need to set it back to initramfs-ostree-torizon-image
INITRAMFS_IMAGE = "initramfs-ostree-torizon-image"
