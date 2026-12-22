#!/bin/sh
#
# shellcheck shell=dash
#

SIGN_KEYS_DIR=$HOME/openwrt-keys

echo "Creating keys directory at ${SIGN_KEYS_DIR}...\n"
mkdir -p "${SIGN_KEYS_DIR}" || exit 1
cd "${SIGN_KEYS_DIR}" || exit 2

echo "Generating an ECDSA P-256 private key...\n"
# Generate an ECDSA P-256 private key (fast and compact)
openssl ecparam -name prime256v1 -genkey -noout -out private-key.pem
chmod 600 private-key.pem

echo "Generating public key...\n"
# Extract the corresponding public key
openssl ec -in private-key.pem -pubout -out public-key.pem

echo "Your signing key is at ${SIGN_KEYS_DIR}/public-key.pem\n"
echo "Your public key will need to be copied to /etc/apk/keys\n" 
echo "Please protect your private key at ${SIGN_KEYS_DIR}/private-key.pem\n"

exit 0

