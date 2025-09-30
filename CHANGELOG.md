# Changelog

All notable changes to PGP-Smarty will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Reorganized project structure following best practices
- Added CONTRIBUTING.md with development guidelines
- Added proper .gitignore
- Added LICENSE (MIT)
- Added CHANGELOG.md

## [1.0.0] - 2025-09-29

### Added
- Initial release
- Main setup script for JCOP 3.0.5 JavaCard configuration
- Support for 6 ECC curves (NIST P-256/384/521, Brainpool variants)
- SmartPGP applet installation via GlobalPlatformPro
- Factory reset functionality
- Multi-distribution support (Debian/Ubuntu, Arch, Fedora/RHEL)
- Comprehensive testing suite (50+ automated tests)
- Complete documentation (README, TESTING guide)

### Key Generation Modes
- On-card generation (maximum security, no backup)
- Local generation with automated backup
- Separate key generation script with full automation

### Testing
- Core test suite (36 tests)
- Advanced integration tests (14 tests)
- Docker container support for clean-room testing
- Comprehensive test documentation

### Documentation
- User guide (README.md)
- Testing plan with 70+ test cases
- Test results and quality metrics
- Security considerations and best practices

### Security Features
- HTTPS-only downloads
- Secure file permissions (600/700)
- No hardcoded secrets
- PIN protection for all card operations
- Encrypted key backups (when using local generation)

### Scripts
- `setup-pgp-javacard.sh` - Main automation script
- `setup-pgp-javacard-v2.sh` (pgp-smarty) - Enhanced with key gen options
- `setup-pgp-javacard-safe.sh` - Read-only card checker
- `generate-keys-local.sh` - Fully automated local key generation
- `lib-keygen.sh` - Reusable key generation library

### Known Limitations
- Ed25519/Cv25519 require JavaCard 3.1+ (not natively supported on JCOP 3.0.5)
- On-card key generation requires interactive PIN entry (by design)
- Revocation certificate generation may require manual steps in some GPG versions

## [0.1.0] - 2025-09-29

### Added
- Initial project setup
- Basic script structure
- Proof of concept functionality

---

## Version Numbering

- **Major version** (X.0.0): Breaking changes, major rewrites
- **Minor version** (0.X.0): New features, non-breaking changes
- **Patch version** (0.0.X): Bug fixes, documentation updates

## Categories

- **Added**: New features
- **Changed**: Changes in existing functionality
- **Deprecated**: Soon-to-be removed features
- **Removed**: Removed features
- **Fixed**: Bug fixes
- **Security**: Security improvements