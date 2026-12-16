#!/bin/sh
set -eu

INSTALL_ROOT=${INSTALL_ROOT:-$(pwd)}
mkdir -p "$INSTALL_ROOT"
cd "$INSTALL_ROOT"

clone_if_missing() {
  destination=$1
  shift

  if [ -d "$destination/.git" ]; then
    echo "Keeping existing checkout at $destination"
    return
  fi

  if [ -e "$destination" ]; then
    echo "Error: $destination exists but is not a Git checkout" >&2
    exit 1
  fi

  "$@"
}

echo "Preparing Live Helper Chat repositories in $INSTALL_ROOT"
clone_if_missing livehelperchat git clone --branch master --depth 1 https://github.com/LiveHelperChat/livehelperchat.git livehelperchat
clone_if_missing lhc-php-resque git clone --branch master --depth 1 https://github.com/LiveHelperChat/lhc-php-resque.git lhc-php-resque
clone_if_missing NodeJS-Helper git clone --depth 1 https://github.com/LiveHelperChat/NodeJS-Helper.git NodeJS-Helper

if [ ! -f livehelperchat/lhc_web/resque.php ]; then
  cp lhc-php-resque/lhcphpresque/doc/resque.php livehelperchat/lhc_web/resque.php
fi

if [ ! -f lhc-php-resque/lhcphpresque/settings/settings.ini.php ]; then
  cp lhc-php-resque/lhcphpresque/settings/settings.ini.default.php lhc-php-resque/lhcphpresque/settings/settings.ini.php
fi
sed -i "s+'localhost'+'redis'+g" lhc-php-resque/lhcphpresque/settings/settings.ini.php

if [ ! -f NodeJS-Helper/nodejshelper/settings/settings.ini.php ]; then
  cp NodeJS-Helper/nodejshelper/settings/settings.ini.default.php NodeJS-Helper/nodejshelper/settings/settings.ini.php
fi
sed -i "s+'localhost'+'redis'+g" NodeJS-Helper/nodejshelper/settings/settings.ini.php
sed -i "s+'port' => null+'port' => (!empty(getenv('LHC_NODE_JS_PORT')) \&\& getenv('LHC_NODE_JS_PORT') != 80 \&\& getenv('LHC_NODE_JS_PORT') != 443 ? getenv('LHC_NODE_JS_PORT') : null)+g" NodeJS-Helper/nodejshelper/settings/settings.ini.php
sed -i "s+'secure' => null+'secure' => (getenv('LHC_NODE_JS_SECURE') == 1 ? true : null)+g" NodeJS-Helper/nodejshelper/settings/settings.ini.php

echo "Activating extensions"
sed -i "s+// 0 => 'customstatus',+'lhcphpresque','nodejshelper'+g" livehelperchat/lhc_web/settings/settings.ini.default.php
sed -i "s+'force_virtual_host' => false,+'force_virtual_host' => true,+g" livehelperchat/lhc_web/settings/settings.ini.default.php
sed -i "s+'worker' => 'http'+'worker' => 'resque'+g" livehelperchat/lhc_web/settings/settings.ini.default.php

echo "Dependencies are ready."
