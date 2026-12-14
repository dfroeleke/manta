# Bauumgebung für den Linux-Port: Rust und die Systembibliotheken, die
# eframe/winit, rfd und die Netzwerk-Crates beim Bauen suchen.
# Nichts davon muss auf dem Rechner selbst installiert sein.
FROM rust:1-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
        pkg-config cmake clang libclang-dev \
        libssl-dev libdbus-1-dev libudev-dev \
        libgtk-3-dev libglib2.0-dev \
        libxkbcommon-dev libxkbcommon-x11-dev libwayland-dev \
        libx11-dev libxcb1-dev libxcb-render0-dev libxcb-shape0-dev libxcb-xfixes0-dev \
        libxcursor-dev libxi-dev libxrandr-dev \
        libgl1-mesa-dev libegl1-mesa-dev libvulkan-dev \
        libfontconfig1-dev libfreetype6-dev \
    && rm -rf /var/lib/apt/lists/* \
    && rustup component add clippy rustfmt

# Starttest ohne echten Bildschirm (scripts/linux-smoke.sh): virtueller
# X-Server, Software-Rendering (llvmpipe/lavapipe), Bildschirmfoto, Eingaben.
RUN apt-get update && apt-get install -y --no-install-recommends \
        xvfb xauth x11-utils xdotool imagemagick \
        libgl1 libegl1 libgl1-mesa-dri mesa-vulkan-drivers libvulkan1 \
        dbus dbus-x11 fonts-dejavu-core \
        zsh \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work

# Testserver für die Netzwerk-Backends (crates/vfs/tests): sshd für SFTP,
# Apache mit mod_dav für WebDAV, vsftpd für FTP/FTPS, Samba für SMB und
# MinIO für S3. Sie laufen nur während der Tests, unprivilegiert auf
# 127.0.0.1 und einem freien Port.
RUN apt-get update && apt-get install -y --no-install-recommends \
        openssh-server openssh-client \
        apache2 apache2-utils \
        vsftpd openssl \
        samba smbclient \
        procps locales \
    && rm -rf /var/lib/apt/lists/* \
    && sed -i 's/^# *\(de_DE.UTF-8\|en_US.UTF-8\)/\1/' /etc/locale.gen && locale-gen
# S3: MinIO wird nicht mehr öffentlich ausgeliefert (weder als Download noch
# als Image). RustFS ist MinIO-kompatibel; minio-shim.sh gibt ihm den Namen
# und die Aufrufe, die die Tests erwarten. RustFS ist gegen musl gebaut.
RUN apt-get update && apt-get install -y --no-install-recommends musl \
    && rm -rf /var/lib/apt/lists/*
COPY --from=rustfs/rustfs:latest /usr/bin/rustfs /usr/local/bin/rustfs
COPY minio-shim.sh /usr/local/bin/minio
RUN chmod 755 /usr/local/bin/minio

# SMB auf Linux läuft über GVfs (gio mount, wie Nemo und Nautilus): dafür
# die Daemons und FUSE. Die SMB-Tests brauchen zusätzlich /dev/fuse im
# Container (scripts/linux-docker.sh reicht es durch, wenn LINUX_FUSE=1).
RUN apt-get update && apt-get install -y --no-install-recommends \
        gvfs gvfs-backends gvfs-daemons gvfs-fuse libglib2.0-bin fuse3 \
        gnome-keyring libsecret-tools \
        poppler-utils ffmpeg ffmpegthumbnailer \
        bubblewrap \
        pcmanfm zip unzip \
    && rm -rf /var/lib/apt/lists/*

# Docker-Anbindung: nur das Kommandozeilenprogramm. Die Tests gegen echte
# Container (MANTA_TEST_CONTAINERS=1) sprechen den Docker-Dienst des
# Rechners an, wenn LINUX_DOCKER_SOCKET=1 dessen Socket durchreicht.
COPY --from=docker:cli /usr/local/bin/docker /usr/local/bin/docker

# AppImage (scripts/linux-appimage.sh): squashfs-tools packt den Inhalt,
# davor kommt das statische Startprogramm des AppImage-Projekts
# (type2-runtime). Mehr braucht ein AppImage nicht; appimagetool ist selbst
# ein AppImage und bräuchte FUSE im Container. cwebp (Paket webp) lässt
# den Bau die Bildschirmfotos des Handbuchs als WebP einbetten statt als PNG.
RUN apt-get update && apt-get install -y --no-install-recommends \
        squashfs-tools desktop-file-utils webp \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL -o /usr/local/share/appimage-runtime-x86_64 \
        https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64 \
    && chmod 644 /usr/local/share/appimage-runtime-x86_64 \
    && sha256sum /usr/local/share/appimage-runtime-x86_64
