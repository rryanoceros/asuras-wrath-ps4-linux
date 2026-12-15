#!/bin/bash
# ps4up.sh - helper that runs on the machine you control the PS4 from (phone or PC)
# usage: ORBIS_IP=<ip under OrbisOS> LINUX_IP=<ip under Linux> ./ps4up.sh boot | ssh | grab
# needs: nc, ssh, scp, and the PS4 Linux Loader ELF in $LOADER_DIR (default ~/ps4_boot)
: "${ORBIS_IP:?set ORBIS_IP to the PS4 address while OrbisOS and GoldHEN are running}"
: "${LINUX_IP:?set LINUX_IP to the PS4 address while Linux is running}"
LOADER_DIR=${LOADER_DIR:-$HOME/ps4_boot}
SSHO="-i $HOME/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

case "$1" in
  boot)
    ELF=$(find "$LOADER_DIR" -type f -name "*1024mb*.elf" | head -n 1)
    [ -f "$ELF" ] || { echo "no *1024mb*.elf in $LOADER_DIR"; exit 1; }
    echo "sending $ELF to $ORBIS_IP"
    nc -w 5 "$ORBIS_IP" 9090 < "$ELF" || nc -w 5 "$ORBIS_IP" 9020 < "$ELF"
    echo "waiting for SSH on $LINUX_IP (up to 4 minutes)"
    for i in $(seq 1 120); do nc -z -w 2 "$LINUX_IP" 22 && break; sleep 2; done
    nc -z -w 2 "$LINUX_IP" 22 && echo "SSH PORT OPEN" || { echo "SSH never opened"; exit 1; }
    ;;
  ssh) exec ssh $SSHO root@"$LINUX_IP" ;;
  grab) mkdir -p "$HOME/runs" && scp -r $SSHO root@"$LINUX_IP":/root/runs/. "$HOME/runs/" && ls "$HOME/runs" ;;
  *) echo "usage: $0 boot | ssh | grab"; exit 1 ;;
esac
