# "Test" is built on Bazzite-Deck: boots into Steam Game Mode (the SteamOS console-style
# library), with a desktop one click away. To boot to the desktop by default instead,
# change this to ghcr.io/ublue-os/bazzite:stable
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-deck:stable

# Build scripts, available during the build but not copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

### Stage 1: compile the Windows 7 desktop (AeroThemePlasma) from source.
# This stage has compilers and -devel packages; only the compiled result (/out)
# goes into the final image.
FROM ${BASE_IMAGE} AS aero-build
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    /ctx/aero/build-aero.sh

### Stage 2: the actual OS image
FROM ${BASE_IMAGE}

### [IM]MUTABLE /opt
## Uncomment to make /opt part of the image (needed by some packages, e.g. google-chrome)
# RUN rm /opt && mkdir /opt

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=aero-build,source=/out,target=/aero \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
