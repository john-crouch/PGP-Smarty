# PGP-Smarty Quick Start Guide

Get up and running in 5 minutes.

## Prerequisites

- JCOP 3.0.5 Classic JavaCard
- PC/SC compatible card reader
- Linux system (Debian/Ubuntu, Arch, or Fedora/RHEL)
- Root access

## Option 1: On-Card Key Generation (Maximum Security)

Keys generated on card, never exist on computer. **No backup possible**.

```bash
# 1. Clone/download the repository
cd PGP-Smarty

# 2. Run the safe checker (read-only)
sudo ./bin/setup-pgp-javacard-safe.sh

# 3. Run full setup
sudo ./bin/setup-pgp-javacard.sh

# 4. Follow prompts to:
#    - Install dependencies
#    - Install SmartPGP applet
#    - Configure for ECC
#    - Generate keys on card
#    - Export public key

# 5. Change default PINs immediately!
gpg --card-edit
gpg/card> admin
gpg/card> passwd
```

**Time**: ~5-10 minutes
**Backup**: None (keys locked to card)

---

## Option 2: Local Key Generation (With Backup)

Keys generated on computer with encrypted backup, then transferred to card.

```bash
# 1. Generate keys with backup
./bin/generate-keys-local.sh \
  --name "Your Name" \
  --email "you@example.com" \
  --curve nistp256 \
  --passphrase "YourSecurePassphrase"

# 2. Follow prompts to:
#    - Generate keys locally
#    - Create encrypted backups
#    - Transfer to card
#    - Cleanup local copies

# 3. Backup the files in ~/pgp-export/
cp -r ~/pgp-export /secure/backup/location/

# 4. Change default PINs
gpg --card-edit
gpg/card> admin
gpg/card> passwd
```

**Time**: ~3-5 minutes
**Backup**: Yes (encrypted in ~/pgp-export/)

---

## Quick Commands

```bash
# Check card status
gpg --card-status

# Test signing
echo "test" | gpg --clearsign

# Export public key
gpg --armor --export YOUR_KEY_ID > pubkey.asc

# Test the card reader
sudo pcsc_scan

# Run tests (no card needed)
./tests/run-tests.sh

# Get help
./bin/pgp-smarty --help
./bin/generate-keys-local.sh --help
```

---

## Troubleshooting

### Card not detected
```bash
# Check reader
lsusb | grep -i "smart\|card\|reader"

# Restart pcscd
sudo systemctl restart pcscd

# Check with GPG
gpg --card-status
```

### "No such device" error
```bash
# Kill existing daemons
gpgconf --kill all

# Restart pcscd
sudo systemctl restart pcscd

# Try again
gpg --card-status
```

### Keys not on card after transfer
```bash
# Verify card status
gpg --card-status | grep "key"

# Re-import public key
gpg --import ~/pgp-export/pgp-public-*.asc

# Check keyring
gpg --list-secret-keys
```

---

## What's Next?

After successful setup:

1. **Secure your backups** (if using local generation)
   - Store encrypted on USB drive
   - Keep offline in safe location
   - Test restoration process

2. **Change default PINs**
   - User PIN: Change from `123456`
   - Admin PIN: Change from `12345678`
   - Use strong, memorable PINs

3. **Test functionality**
   - Sign a test message
   - Encrypt and decrypt
   - Verify authentication works

4. **Distribute public key**
   - Upload to key server: `gpg --send-keys YOUR_KEY_ID`
   - Share via website/email
   - Add to GitHub/GitLab profile

5. **Configure GPG**
   - Set as default signing key
   - Configure git signing
   - Set up SSH authentication

---

## Support

- **Documentation**: See [README.md](README.md) for full details
- **Testing**: See [docs/TESTING.md](docs/TESTING.md) for test procedures
- **Issues**: Check existing issues or open a new one
- **Security**: Never share your private keys or PINs!

---

## Quick Reference Card

| Task | Command |
|------|---------|
| Card status | `gpg --card-status` |
| Change PIN | `gpg --card-edit` → `admin` → `passwd` |
| Sign | `echo "test" \| gpg --clearsign` |
| Encrypt | `gpg -e -r YOUR_EMAIL file.txt` |
| Decrypt | `gpg -d file.txt.gpg` |
| Export public | `gpg --armor --export KEY_ID` |
| Backup keys | Files in `~/pgp-export/` |
| Factory reset | `sudo ./bin/setup-pgp-javacard.sh --reset-only` |

---

**Remember**:
- 🔐 Change default PINs immediately
- 💾 Backup your keys (if using local generation)
- 🧪 Test on non-production cards first
- 📖 Read the full README for details