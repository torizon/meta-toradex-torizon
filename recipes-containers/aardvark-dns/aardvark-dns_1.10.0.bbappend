FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# time 0.3.30 does not build with Rust 1.80 or newer (meta-lts-mixins).
# https://github.com/time-rs/time/issues/693
SRC_URI += "file://0001-Cargo.lock-update-time-to-0.3.36.patch"

SRC_URI:remove = " \
    crate://crates.io/time/0.3.30 \
    crate://crates.io/time-macros/0.2.15 \
"
SRC_URI += " \
    crate://crates.io/num-conv/0.1.0 \
    crate://crates.io/time/0.3.36 \
    crate://crates.io/time-macros/0.2.18 \
"
SRC_URI[num-conv-0.1.0.sha256sum] = "51d515d32fb182ee37cda2ccdcb92950d6a3c2893aa280e540671c2cd0f3b1d9"
SRC_URI[time-0.3.36.sha256sum] = "5dfd88e563464686c916c7e46e623e520ddc6d79fa6641390f2e3fa86e83e885"
SRC_URI[time-macros-0.2.18.sha256sum] = "3f252a68540fde3a3877aeea552b832b40ab9a69e318efd078774a01ddee1ccf"
