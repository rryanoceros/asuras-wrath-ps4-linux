#!/bin/bash
# precheck.sh - run before EVERY push (after "git add -A"). Refuses to continue if the repo
# contains game files, console files, keys, tokens or large files.
bad=0
chk() { if [ -n "$2" ]; then echo "BLOCKED: $1"; echo "$2" | head -10; bad=1; fi; }
chk "game or console files" "$(git ls-files | grep -iE '\.(xex|iso|xxx|tfc|bik|pkg|xsh|xpso|elf)$|eap_hdd_key|initramfs|bzImage|distro\.tar')"
chk "private keys or host keys" "$(git ls-files | grep -iE 'id_(rsa|ed25519|ecdsa)$|_key$|\.pem$|authorized_keys|ssh_host')"
chk "file larger than 5 MB" "$(git ls-files | while read -r f; do [ -f "$f" ] && [ "$(wc -c < "$f")" -gt 5242880 ] && echo "$f"; done)"
chk "private key text inside a file" "$(git grep -lE 'BEGIN (OPENSSH|RSA|EC|DSA) PRIVATE KEY' || true)"
chk "token-like strings" "$(git grep -nIE 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}' || true)"
if [ "$bad" -eq 0 ]; then echo "precheck OK"; else echo "precheck FAILED: fix the items above before pushing"; exit 1; fi
