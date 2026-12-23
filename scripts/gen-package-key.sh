#!/bin/sh
#
# shellcheck shell=dash
#

SIGN_KEYS_DIR="$1"
if [ -z "$SIGN_KEYS_DIR" ]; then
  SIGN_KEYS_DIR="${PWD}/keys"
fi

# Check for openssl binary to use
if [ ! "$(which openssl 2> /dev/null)" ] ;then
  echo "CRITICAL: Failed to find openssl binary -- please install this using"
  echo "your distribution's package manager and then re-run this script."
  echo
  exit 2 # ENOENT
fi

# Safety net for the end-user to safeguard against overwriting existing
# signing keys
if [ -r "${SIGN_KEYS_DIR}/private-key.pem" ]; then
  echo "ERROR: An existing private key was found -- you must remove the key at"
  echo "${SIGN_KEYS_DIR}/private-key.pem in order to continue."
  exit 0 # EEXIST
fi

# Safety net for the end-user to safeguard against overwriting existing
# signing keys
if [ -r "${SIGN_KEYS_DIR}/public-key.pem" ]; then
  echo "ERROR: An existing public key was found -- you must remove the key at"
  echo "${SIGN_KEYS_DIR}/public-key.pem in order to continue."
  exit 0 # EEXIST
fi

echo "Creating keys directory at ${SIGN_KEYS_DIR}..."
mkdir -pv "${SIGN_KEYS_DIR}" || exit 1
cd "${SIGN_KEYS_DIR}" || exit 2

# Generate an ECDSA P-256 private key (fast and compact)
echo "Generating an ECDSA P-256 private key..."
openssl ecparam -name prime256v1 -genkey -noout -out private-key.pem
chmod 600 private-key.pem

# Extract the corresponding public key
echo "Generating public key..."
openssl ec -in private-key.pem -pubout -out public-key.pem

# Success!
echo "Your signing key is at ${SIGN_KEYS_DIR}/public-key.pem"
echo "Your public key will need to be copied to /etc/apk/keys"
echo
echo "Please protect your private key at ${SIGN_KEYS_DIR}/private-key.pem"
echo "If lost, you will need to re-generate your signing keys with this"
echo "script."

exit 0
