FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "\
    file://plymouth \
    file://ostree \
    file://kmod \
    file://0001-Mount-run-with-tmpfs.patch \
    file://0002-only-scan-for-block-devices.patch \
    file://0003-notify-newroot-for-plymouth.patch \
"

SRC_URI:append:cfs-support = "\
    file://composefs \
    file://80-composefs.conf \
    file://machineid \
"

SRC_URI:remove:tegra = "\
    file://0002-only-scan-for-block-devices.patch \
"

SRC_URI:append:tdx-signed = "\
    file://ostreeuki \
"

PACKAGES:append = " \
    initramfs-module-plymouth \
    initramfs-module-ostree \
    initramfs-module-kmod \
"

PACKAGES:append:tdx-signed = " \
    initramfs-module-ostreeuki \
"

PACKAGES:append:cfs-support = "\
    initramfs-module-composefs \
    initramfs-module-machineid \
"

SUMMARY:initramfs-module-plymouth = "initramfs support for plymouth"
RDEPENDS:initramfs-module-plymouth = "${PN}-base plymouth ${@bb.utils.contains('DISTRO_FEATURES', 'systemd', 'systemd-udev-rules', '', d)}"
FILES:initramfs-module-plymouth = "/init.d/02-plymouth"

SUMMARY:initramfs-module-ostree = "initramfs support for ostree based filesystems"
RDEPENDS:initramfs-module-ostree = "${PN}-base ostree-switchroot"
FILES:initramfs-module-ostree = "/init.d/95-ostree"

SUMMARY:initramfs-module-ostreeuki = "initramfs support for resolving OSTree deployments from systemd-boot UKI entries"
RDEPENDS:initramfs-module-ostreeuki = "${PN}-base"
FILES:initramfs-module-ostreeuki = "/init.d/93-ostreeuki"

SUMMARY:initramfs-module-composefs = "initramfs support for booting composefs images"
RDEPENDS:initramfs-module-composefs = "${PN}-base"
RDEPENDS:initramfs-module-composefs:append:cfs-signed = " fsverity-utils e2fsprogs-tune2fs"
FILES:initramfs-module-composefs = "\
    /init.d/94-composefs \
    ${nonarch_libdir}/ostree/prepare-root.conf \
"
FILES:initramfs-module-composefs:append:cfs-signed = "\
    ${sysconfdir}/ostree/initramfs-root-binding.key \
"

SUMMARY:initramfs-module-machineid = "initramfs support for keeping the machine ID with a transient /etc"
RDEPENDS:initramfs-module-machineid = "${PN}-base initramfs-module-composefs"
FILES:initramfs-module-machineid = "/init.d/93-machineid"

require initramfs-graphics.inc

SUMMARY:initramfs-module-kmod = "initramfs support for loading kernel modules"
FILES:initramfs-module-kmod = "\
    /init.d/01-kmod \
    /etc/modules-load.d/* \
"
RDEPENDS:initramfs-module-kmod = "${@get_initramfs_kmods(d)} ${PN}-base"

do_install:append() {
    install -m 0755 ${WORKDIR}/plymouth ${D}/init.d/02-plymouth
    install -m 0755 ${WORKDIR}/ostree ${D}/init.d/95-ostree
    install -m 0755 ${WORKDIR}/kmod ${D}/init.d/01-kmod
}

do_install:append:tdx-signed() {
    install -m 0755 ${WORKDIR}/ostreeuki ${D}/init.d/93-ostreeuki
}

require recipes-extended/ostree/ostree-prepare-root.inc

CFS_UPGRADE_ENABLE ?= "0"

RRECOMMENDS:initramfs-module-kmod:append:cfs-support = " \
    kernel-module-erofs \
    kernel-module-overlay \
"

do_install:append:cfs-support() {
    # Bundled into initramfs-module-kmod:
    install -d ${D}/etc/modules-load.d/
    install -m 0755 ${WORKDIR}/80-composefs.conf ${D}/etc/modules-load.d/80-composefs.conf

    # Bundled into initramfs-module-composefs:
    install -m 0755 ${WORKDIR}/composefs ${D}/init.d/94-composefs
    sed -i -e 's/@@CFS_UPGRADE_ENABLE@@/${CFS_UPGRADE_ENABLE}/g' ${D}/init.d/94-composefs

    # Keeps the machine ID when /etc is transient; runs before ostree-prepare-root:
    install -m 0755 ${WORKDIR}/machineid ${D}/init.d/93-machineid

    # Bundled into initramfs-module-composefs:
    install -d ${D}${nonarch_libdir}/ostree/
    install -m 0644 /dev/null ${D}${nonarch_libdir}/ostree/prepare-root.conf
    write_prepare_root_config ${D}${nonarch_libdir}/ostree/prepare-root.conf
}

require recipes-extended/ostree/gen-cfs-keys.inc

generate_cfs_keys[lockfiles] += "${DEPLOY_DIR_IMAGE}/cfskeys.lock"
generate_cfs_keys() {
    gen_cfs_keys
}

CFS_INSTALL_PREFUNCS_COND ?= " generate_cfs_keys"
CFS_INSTALL_PREFUNCS ?= \
    "${@d.getVar('CFS_INSTALL_PREFUNCS_COND') if 'cfs-signed' in d.getVar('OVERRIDES').split(':') else ''}"
CFS_INSTALL_DEPENDS_COND ?= "\
    coreutils-native:do_populate_sysroot \
    openssl-native:do_populate_sysroot \
"
CFS_INSTALL_DEPENDS ?= \
    "${@d.getVar('CFS_INSTALL_DEPENDS_COND') if 'cfs-signed' in d.getVar('OVERRIDES').split(':') else ''}"

CFS_INSTALL_FILE_CHECKSUMS ?= "${@cfs_get_key_file_checksums(d)}"

do_install[prefuncs] += "${CFS_INSTALL_PREFUNCS}"
do_install[depends] += "${CFS_INSTALL_DEPENDS}"
do_install[file-checksums] += "${CFS_INSTALL_FILE_CHECKSUMS}"

# 'nostamp' is only needed when 'cfs-signed' is active, because that feature
# generates cryptographic keys at build time, making the task non-cacheable
# since the keys might change. For projects not using 'cfs-signed', there are
# no keys involved and the task is deterministic, so setting 'nostamp'
# unconditionally would cause taint propagation to all dependent tasks,
# eventually breaking the build.
#
# FIXME: due to Yocto bug #13808, it is not possible to use an inline python
# function to set flags conditionally. An anonymous function is required
# instead. This can be simplified once the bug has been fixed.
python() {
    if 'cfs-signed' in (d.getVar('OVERRIDES') or '').split(':'):
        d.setVarFlag('do_install', 'nostamp', '1')
}

do_install:append:cfs-signed() {
    # Bundled into initramfs-module-composefs:
    install -d ${D}${sysconfdir}/ostree/
    install -m 0644 ${CFS_SIGN_KEYDIR}/${CFS_SIGN_KEYNAME}.pub \
    	            ${D}${sysconfdir}/ostree/initramfs-root-binding.key
}

do_install:append() {
    if [ -n "${INITRAMFS_EXTRA_KMODS}" ]; then
        install -d ${D}${sysconfdir}/modules-load.d/
        install -m 0755 /dev/null ${D}${sysconfdir}/modules-load.d/50-graphics.conf
        for i in ${INITRAMFS_EXTRA_KMODS}; do
            echo "${i}" >> ${D}${sysconfdir}/modules-load.d/50-graphics.conf
        done
    fi
}

# Required to ensure runtime SPDX data is updated when kernel modules change
do_create_runtime_spdx[rdeptask] = "virtual/kernel:do_create_runtime_spdx"
