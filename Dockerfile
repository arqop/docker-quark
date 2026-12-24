# syntax=docker/dockerfile:1
FROM ubuntu:18.04@sha256:152dc042452c496007f07ca9127571cb9c29697f42acbfad72324b2bb2e43c98 AS build
ARG SOURCE_COMMIT=b3dc5f2f37732b49b581572a041931df1484e329
ARG SOURCE_ARCHIVE_SHA256=8d2afd89105be860ecc75ecc77fbeb19fee20c3520d106c5b89c3a859149c50b
ARG MAKE_JOBS=4
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git build-essential autoconf automake libtool pkg-config python3 libssl1.0-dev libevent-dev libboost-system-dev libboost-filesystem-dev libboost-chrono-dev libboost-program-options-dev libboost-test-dev libboost-thread-dev libdb-dev libdb++-dev bsdmainutils binutils \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp
RUN curl --fail --show-error --location --retry 3 "https://codeload.github.com/arqop/quark/tar.gz/$SOURCE_COMMIT" -o source.tar.gz \
 && echo "$SOURCE_ARCHIVE_SHA256  source.tar.gz" | sha256sum --check --strict \
 && mkdir source && tar -xzf source.tar.gz -C source --strip-components=1
WORKDIR /tmp/source
COPY enable-pos-worker.py /tmp/enable-pos-worker.py
RUN python3 /tmp/enable-pos-worker.py && sed -i 's/-fno-pie/-no-pie/g' configure.ac \
 && sed -Ei '/base58Prefixes.*= *list_of/s/;/.convert_to_container<std::vector<unsigned char> >();/' src/chainparams.cpp \
 && ./autogen.sh \
 && CPPFLAGS="${CPPFLAGS:-} -DBOOST_BIND_GLOBAL_PLACEHOLDERS" ./configure --with-incompatible-bdb --with-daemon --with-utils --without-gui --without-miniupnpc --disable-tests \
 && make -j"$MAKE_JOBS" \
 && install -d /out/bin && install -m 0755 src/quarkd src/quark-cli /out/bin/ \
 && strip --strip-unneeded /out/bin/quarkd /out/bin/quark-cli

FROM ubuntu:18.04@sha256:152dc042452c496007f07ca9127571cb9c29697f42acbfad72324b2bb2e43c98
ARG SOURCE_COMMIT=b3dc5f2f37732b49b581572a041931df1484e329
ARG QUARK_VERSION=0.10.8.0
LABEL org.opencontainers.image.title="Quark daemon" org.opencontainers.image.source="https://github.com/arqop/docker-quark" org.opencontainers.image.revision="$SOURCE_COMMIT" org.opencontainers.image.version="$QUARK_VERSION"
ENV DEBIAN_FRONTEND=noninteractive HOME=/home/quarkcoin
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libevent-2.1-6 libevent-pthreads-2.1-6 libssl1.0.0 libboost-system1.65.1 libboost-filesystem1.65.1 libboost-thread1.65.1 libboost-program-options1.65.1 libboost-chrono1.65.1 libdb5.3 libdb5.3++ \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --system --gid 10001 quarkcoin \
 && useradd --system --uid 10001 --gid 10001 --create-home --home-dir /home/quarkcoin --shell /usr/sbin/nologin quarkcoin \
 && install -d -o 10001 -g 10001 /home/quarkcoin/.quarkcoin /usr/share/doc/quark
COPY --from=build /out/bin/ /usr/local/bin/
COPY --from=build /tmp/source/COPYING /usr/share/doc/quark/COPYING
RUN ldd /usr/local/bin/quarkd > /tmp/daemon-ldd && ldd /usr/local/bin/quark-cli > /tmp/cli-ldd \
 && cat /tmp/daemon-ldd /tmp/cli-ldd && ! grep -F 'not found' /tmp/daemon-ldd /tmp/cli-ldd \
 && /usr/local/bin/quarkd --version 2>&1 | grep -F "$QUARK_VERSION" \
 && rm /tmp/daemon-ldd /tmp/cli-ldd
WORKDIR /home/quarkcoin
USER 10001:10001
VOLUME ["/home/quarkcoin/.quarkcoin"]
EXPOSE 14821/tcp
ENTRYPOINT ["quarkd"]
