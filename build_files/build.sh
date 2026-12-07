#!/bin/bash

set -ouex pipefail
FEDORA_VERSION=$(rpm -E %fedora)

# On the staging branch (RAKUOS_STAGING=1, set via --build-arg from CI)
# install the staging os-release identity instead of the stable one, so
# staging images identify themselves as "RakuOS KDE Staging".
RAKUOS_RELEASE_PKG="rakuos-release-kde"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_RELEASE_PKG="rakuos-release-kde-staging"
fi

# Same for RakuOS System: staging images install its -staging build (from
# rakuos-system's staging branch), which provides the stable name.
RAKUOS_SYSTEM_PKG="rakuos-system-kirigami"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_SYSTEM_PKG="rakuos-system-staging-kirigami"
fi

# And for the Software Center and the Welcome app.
RAKUOS_SOFTWARE_PKG="rakuos-software-kirigami"
RAKUOS_WELCOME_PKG="rakuos-welcome-kirigami"
if [ "${RAKUOS_STAGING:-0}" = "1" ]; then
    RAKUOS_SOFTWARE_PKG="rakuos-software-staging-kirigami"
    RAKUOS_WELCOME_PKG="rakuos-welcome-staging-kirigami"
fi

# Terra ships disabled by default (third-party repos are opt-in), so enable
# it here in case any packages below come from Terra; post-build.sh disables
# it again before the image is finalized.
rum config-manager --default --set-enabled terra
# RPM Fusion is disabled in the base image too; turn its default repos back
# on (the list base post-build.sh recorded). post-build.sh disables them again.
rum config-manager --default --set-enabled $(cat /usr/share/rakuos/rpmfusion-default-repos)

## Install packages
# oo7 (from the base image) is the Secret Service. KWallet itself stays
# (Plasma needs kf6-kwallet): kwalletd6 forwards KWallet API calls to the
# Secret Service, so KDE apps' secrets land in oo7. Without pam-kwallet,
# KDE's own provider (ksecretd) isn't started at login and can't take the
# org.freedesktop.secrets name from oo7.
rum install -y --exclude=pam-kwallet --exclude=kwalletmanager5 --skip-broken --skip-unavailable akonadi-server \
  akonadi-server-mysql \
  ark \
  bluedevil \
  bluez \
  bluez-obexd \
  bluez-cups \
  breeze-gtk \
  breeze-icon-theme \
  dolphin \
  flatpak-kcm \
  fprintd-pam \
  koko \
  icoutils \
  kaccounts-integration-qt6 \
  kaccounts-providers \
  kate \
  kcalc \
  kcm_systemd \
  kde-gtk-config \
  kde-partitionmanager \
  kdegraphics-thumbnailers \
  kdialog \
  kdotool \
  kf6-kimageformats \
  kinfocenter \
  kio-admin \
  kio-gdrive \
  kmenuedit \
  konsole \
  kscreen \
  ksshaskpass \
  kwin \
  libappindicator-gtk3 \
  okular \
  plasma-browser-integration \
  plasma-desktop \
  plasma-foreground-booster-dmemcg \
  plasma-login-manager \
  plasma-nm \
  plasma-pa \
  plasma-systemmonitor \
  plasma-workspace \
  plasma-workspace-wayland \
  qt6-qtimageformats \
  ${RAKUOS_RELEASE_PKG} \
  ${RAKUOS_SOFTWARE_PKG} \
  ${RAKUOS_SYSTEM_PKG} \
  ${RAKUOS_WELCOME_PKG} \
  samba-usershares \
  signon-kwallet-extension \
  spectacle \
  system-config-printer \
  systemd-oomd-defaults \
  udisks2

## The whole Colloid icon pack (every colorscheme and folder color, the Light
## versions). rakuos-branding only brings Colloid and Colloid-Dark; the full
## pack is opt-in on Origami, so it is installed here, per desktop image.
rum install -y rakuos-icon-theme-full

## Remove packages
rum remove -y plasma-discover \
  plasma-discover-offline-updates \
  plasma-discover-packagekit \
  plasma-welcome \
  plasma-welcome-fedora

## Remove Fedora Look and Feel
rm -rf /usr/share/plasma/look-and-feel/org.fedoraproject.fedora.desktop
rm -rf /usr/share/plasma/look-and-feel/org.fedoraproject.fedoradark.desktop
rm -rf /usr/share/plasma/look-and-feel/org.fedoraproject.fedoralight.desktop

## Remove Fedora Wallpapers
rm /usr/share/wallpapers/Fedora
rm -rf /usr/share/wallpapers/F${FEDORA_VERSION}

#KDE customizations
rm /usr/share/applications/org.kde.foreground-booster.desktop
sed -i '$r /usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/rakuos-pins.js' /usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js

## Enable Services
systemctl enable plasmalogin.service
