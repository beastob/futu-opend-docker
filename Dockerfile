# syntax=docker/dockerfile:1

# =============================================================================
# Multi-arch Futu OpenD 10.12.7208 image (linux/amd64 + linux/arm64)
#
# Futu only publishes Linux x86-64 binaries.
# - linux/amd64: runs FutuOpenD natively
# - linux/arm64: bundles qemu-x86_64 + minimal x86-64 glibc/libstdc++ sysroot
#   so the container runs on any ARM64 Linux host without host binfmt setup.
# =============================================================================

# Stage 1: Minimal x86-64 sysroot (used by arm64 stage to provide x86-64 libs)
FROM --platform=linux/amd64 ubuntu:22.04 AS amd64-sysroot
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    libstdc++6 \
    libgcc-s1 \
    zlib1g \
    && rm -rf /var/lib/apt/lists/*

# Stage 2a: Native amd64 runtime
FROM ubuntu:22.04 AS runtime-amd64
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    tzdata \
    procps \
    libstdc++6 \
    libgcc-s1 \
    zlib1g \
    && rm -rf /var/lib/apt/lists/*

# Stage 2b: arm64 runtime with bundled qemu-x86_64 and x86-64 sysroot
FROM ubuntu:22.04 AS runtime-arm64
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    tzdata \
    procps \
    qemu-user \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /usr/x86_64-linux-gnu/lib /usr/x86_64-linux-gnu/usr/lib /usr/x86_64-linux-gnu/lib64

COPY --from=amd64-sysroot /lib/x86_64-linux-gnu /usr/x86_64-linux-gnu/lib/x86_64-linux-gnu
COPY --from=amd64-sysroot /usr/lib/x86_64-linux-gnu /usr/x86_64-linux-gnu/usr/lib/x86_64-linux-gnu
RUN ln -sf ../lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 /usr/x86_64-linux-gnu/lib64/ld-linux-x86-64.so.2

# Stage 3: Final image selected by TARGETARCH
ARG TARGETARCH
FROM runtime-${TARGETARCH} AS final

ARG TARGETARCH
ENV TZ=Asia/Hong_Kong \
    LD_LIBRARY_PATH=/opt/futu-opend

WORKDIR /opt/futu-opend

# Copy CLI FutuOpenD files (excluding GUI package via .dockerignore)
COPY Futu_OpenD_10.12.7208_Ubuntu18.04/ /opt/futu-opend/
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh \
    /opt/futu-opend/FutuOpenD \
    /opt/futu-opend/FTWebSocket \
    /opt/futu-opend/FTUpdate \
    && if [ "${TARGETARCH}" = "arm64" ]; then \
        mv /opt/futu-opend/FutuOpenD /opt/futu-opend/FutuOpenD.x86_64 && \
        printf '#!/bin/sh\nexec qemu-x86_64 -L /usr/x86_64-linux-gnu /opt/futu-opend/FutuOpenD.x86_64 "$@"\n' > /opt/futu-opend/FutuOpenD && \
        chmod +x /opt/futu-opend/FutuOpenD && \
        mv /opt/futu-opend/FTWebSocket /opt/futu-opend/FTWebSocket.x86_64 && \
        printf '#!/bin/sh\nexec qemu-x86_64 -L /usr/x86_64-linux-gnu /opt/futu-opend/FTWebSocket.x86_64 "$@"\n' > /opt/futu-opend/FTWebSocket && \
        chmod +x /opt/futu-opend/FTWebSocket; \
    fi

# Persist device state, login cache, and default logs across container restarts
VOLUME ["/root/.com.futunn.FutuOpenD"]

# 11111: OpenAPI TCP | 22222: Telnet console (optional) | 33333: WebSocket (optional)
EXPOSE 11111 22222 33333

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
