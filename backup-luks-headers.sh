#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <destination>"
    exit 1
fi

DEST="$1"
HOST=$(hostname -s)

sudo mkdir -p "$DEST"
sudo chmod 700 "$DEST"

while read -r DEV; do
    NAME=$(basename "$DEV")
    UUID=$(sudo cryptsetup luksUUID "$DEV")

    echo "Sauvegarde de $DEV (UUID: $UUID)"

    sudo cryptsetup luksHeaderBackup "$DEV" \
        --header-backup-file "$DEST/${HOST}-${NAME}.img"
done < <(lsblk -rpno NAME,FSTYPE | awk '$2 == "crypto_LUKS" {print $1}')

echo "Sauvegardes terminées dans $DEST"
