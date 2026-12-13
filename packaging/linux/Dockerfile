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
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work
