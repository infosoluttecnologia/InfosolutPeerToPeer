#!/bin/bash
# InfosolutPeerToPeer no Linux: monta o .deb e o .rpm a partir da pasta do programa que o Flutter gerou
# (flutter/build/linux/x64/release/bundle). Tudo com o nome próprio (pacote, pasta, executável e serviço
# "infosolutpeertopeer"), para conviver com um RustDesk oficial instalado na mesma máquina.
# O programa usa o nome em minúsculas para achar o próprio serviço e processos (src/platform/linux.rs),
# por isso o executável e o serviço precisam ter exatamente esse nome.
# Uso (na raiz do repositório): res/infosolut/linux/empacotar.sh <versão> <pasta de saída>
set -euo pipefail

VERSAO=$1
SAIDA=$(realpath -m "$2")
NOME=infosolutpeertopeer
APP=InfosolutPeerToPeer
BUNDLE=flutter/build/linux/x64/release/bundle
DESCR="Acesso remoto Infosolut (baseado no RustDesk, AGPL-3.0)"
SITE=https://github.com/infosoluttecnologia/InfosolutPeerToPeer

[ -x "$BUNDLE/rustdesk" ] || { echo "faltou $BUNDLE/rustdesk"; exit 1; }
mkdir -p "$SAIDA"
TMP=$(mktemp -d)
RAIZ=$TMP/raiz
PASTA=$RAIZ/usr/share/$NOME
mkdir -p "$PASTA/files"
cp -a "$BUNDLE"/. "$PASTA"/
mv "$PASTA/rustdesk" "$PASTA/$NOME"

cat >"$PASTA/files/$NOME.service" <<EOF
[Unit]
Description=$APP ($DESCR)
Requires=network.target
After=systemd-user-sessions.service

[Service]
Type=simple
ExecStart=/usr/bin/$NOME --service
# encerra o --server e o --cm das sessões junto com o serviço
ExecStop=/usr/bin/pkill -f "$NOME --"
PIDFile=/run/$NOME.pid
KillMode=mixed
TimeoutStopSec=30
User=root
LimitNOFILE=100000
Environment="PULSE_LATENCY_MSEC=60" "PIPEWIRE_LATENCY=1024/48000"

[Install]
WantedBy=multi-user.target
EOF

# Mesmos passos no .deb e no .rpm. "remove" (dpkg) e "0" (rpm) = desinstalação; atualização mantém o serviço.
POS="ln -sf /usr/share/$NOME/$NOME /usr/bin/$NOME
if [ -d /run/systemd/system ]; then
  cp /usr/share/$NOME/files/$NOME.service /etc/systemd/system/$NOME.service
  systemctl daemon-reload
  systemctl enable $NOME
  systemctl restart $NOME
fi"
PRE_REMOVER="case \"\$1\" in
  remove|0)
    if [ -d /run/systemd/system ]; then
      systemctl stop $NOME || true
      systemctl disable $NOME || true
      rm -f /etc/systemd/system/$NOME.service
      systemctl daemon-reload || true
    fi
    rm -f /usr/bin/$NOME
    ;;
esac"

# .deb (Debian, Ubuntu, Mint...). Dependências iguais às do RustDesk oficial (build.py).
mkdir -p "$RAIZ/DEBIAN"
cat >"$RAIZ/DEBIAN/control" <<EOF
Package: $NOME
Version: $VERSAO
Architecture: amd64
Maintainer: Infosolut <$SITE>
Homepage: $SITE
Section: net
Priority: optional
Depends: libgtk-3-0t64 | libgtk-3-0, libxcb-randr0, libxdo3 | libxdo4, libxfixes3, libxcb-shape0, libxcb-xfixes0, libasound2t64 | libasound2, libsystemd0, curl, libva2, libva-drm2, libva-x11-2, libgstreamer-plugins-base1.0-0, gstreamer1.0-pipewire
Recommends: libayatana-appindicator3-1
Description: $DESCR
EOF
printf '#!/bin/sh\nset -e\n%s\n' "$POS" >"$RAIZ/DEBIAN/postinst"
printf '#!/bin/sh\n%s\nexit 0\n' "$PRE_REMOVER" >"$RAIZ/DEBIAN/prerm"
chmod 755 "$RAIZ/DEBIAN/postinst" "$RAIZ/DEBIAN/prerm"
dpkg-deb --root-owner-group -Zxz -b "$RAIZ" "$SAIDA/$APP-$VERSAO-x86_64.deb"
rm -rf "$RAIZ/DEBIAN"

# .rpm (RHEL/Rocky/Alma 8+, Fedora). Sem dependências automáticas: o pacote traz as bibliotecas do Flutter
# e as do sistema ficam no Requires (como no rpm-flutter.spec do RustDesk). Glibc mínima: 2.27 (Ubuntu 18.04),
# então CentOS 7 (2.17) não roda.
cat >"$TMP/$NOME.spec" <<EOF
%define _build_id_links none
%define debug_package %{nil}
%define __os_install_post %{nil}
Name:       $NOME
Version:    $VERSAO
Release:    0
Summary:    $DESCR
License:    AGPL-3.0
URL:        $SITE
Vendor:     Infosolut
AutoReqProv: no
Requires:   gtk3 libxcb libXfixes alsa-lib libva gstreamer1-plugins-base
Recommends: libxdo libayatana-appindicator-gtk3

%description
$DESCR

%install
cp -a $RAIZ/. %{buildroot}/

%files
%defattr(-,root,root,-)
/usr/share/$NOME

%post
$POS

%preun
$PRE_REMOVER
EOF
rpmbuild -bb --define "_topdir $TMP/rpm" --target x86_64 "$TMP/$NOME.spec"
mv "$TMP"/rpm/RPMS/x86_64/$NOME-$VERSAO-0.x86_64.rpm "$SAIDA/$APP-$VERSAO-x86_64.rpm"

rm -rf "$TMP"
(cd "$SAIDA" && sha256sum *.deb *.rpm | tee SHA256SUMS.txt)
