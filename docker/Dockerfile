# Legacy 32-bit iOS build image based on the reproducible workflow used by
# the LegacyFixes project. The exact Theos toolchain can be pinned by digest
# once this project establishes its first known-good build.
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates curl git make perl rsync zip unzip xz-utils \
    build-essential fakeroot libxml2 libtinfo6 sudo python3 dpkg-dev \
    && rm -rf /var/lib/apt/lists/*
RUN useradd -m -s /bin/bash builder \
    && echo 'builder ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
USER builder
ENV HOME=/home/builder \
    THEOS=/home/builder/theos \
    CI=1 \
    PATH=/home/builder/theos/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
RUN bash -c "$(curl -fsSL https://raw.githubusercontent.com/theos/theos/master/bin/install-theos)"
RUN "$THEOS/bin/install-sdk" iPhoneOS9.3
# Work around the iOS 9.3 SDK's unresolved liblaunch re-export when linked
# with the Linux ld64 toolchain. This matches the upstream legacy toolchain.
RUN sed -i 's| /usr/lib/system/liblaunch\.dylib,||' \
    "$THEOS/sdks/iPhoneOS9.3.sdk/usr/lib/libSystem.tbd" || true
RUN chmod 0755 /home/builder
USER builder
WORKDIR /work
CMD ["bash"]
