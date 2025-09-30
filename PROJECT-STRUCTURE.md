# PGP-Smarty Project Structure

```
PGP-Smarty/
│
├── 📁 bin/                             # Executable Scripts
│   ├── pgp-smarty ⭐                   # Main enhanced script
│   ├── setup-pgp-javacard.sh           # Original main script
│   ├── setup-pgp-javacard-safe.sh      # Safe read-only checker
│   └── generate-keys-local.sh          # Automated local key generation
│
├── 📁 lib/                             # Shared Libraries
│   └── lib-keygen.sh                   # Key generation functions
│
├── 📁 tests/                           # Test Suite
│   ├── run-tests.sh                    # Master test runner
│   ├── test-runner.sh                  # Core tests (36 tests)
│   └── advanced-tests.sh               # Integration tests (14 tests)
│
├── 📁 docs/                            # Documentation
│   ├── TESTING.md                      # Comprehensive testing guide (70+ tests)
│   ├── TEST-RESULTS.md                 # Latest automated test results
│   └── TESTING-SUMMARY.txt             # Quick test summary
│
├── 📁 examples/                        # Usage Examples (future)
│   └── (planned)
│
├── 📁 .github/                         # GitHub Configuration (future)
│   └── workflows/                      # CI/CD pipelines (planned)
│
├── 📁 .tmp/                            # Temporary Files (gitignored)
│   ├── gp.jar                          # GlobalPlatformPro (downloaded)
│   ├── SmartPGPApplet.cap              # SmartPGP applet (downloaded)
│   └── *.txt                           # Temporary scripts
│
├── 📄 README.md ⭐                     # Main documentation
├── 📄 QUICKSTART.md                    # Quick start guide (5 minutes)
├── 📄 CONTRIBUTING.md                  # Contribution guidelines
├── 📄 CHANGELOG.md                     # Version history
├── 📄 LICENSE                          # MIT License
├── 📄 .gitignore                       # Git ignore rules
├── 📄 Dockerfile.test                  # Test container
└── 📄 PROJECT-STRUCTURE.md             # This file

```

## Directory Purpose

### `/bin` - Executables
Production-ready scripts that users run directly.

**Main Scripts**:
- `pgp-smarty`: Enhanced version with key generation options
- `setup-pgp-javacard.sh`: Original full automation
- `setup-pgp-javacard-safe.sh`: Safe card inspection (read-only)
- `generate-keys-local.sh`: Fully automated local key generation

### `/lib` - Libraries
Reusable code sourced by main scripts.

**Libraries**:
- `lib-keygen.sh`: Key generation functions (on-card & local)

### `/tests` - Test Suite
All testing infrastructure and test cases.

**Test Scripts**:
- `run-tests.sh`: Orchestrates all tests
- `test-runner.sh`: Core functionality tests
- `advanced-tests.sh`: Integration and advanced tests

### `/docs` - Documentation
Detailed documentation beyond main README.

**Documents**:
- `TESTING.md`: Complete testing procedures
- `TEST-RESULTS.md`: Latest test execution results
- `TESTING-SUMMARY.txt`: Quick test summary

### `/examples` - Examples (Planned)
Usage examples and sample configurations.

### `/.github` - GitHub (Planned)
GitHub-specific files (workflows, issue templates, etc.)

---

## File Categories

### 📘 Documentation Files
| File | Purpose |
|------|---------|
| README.md | Main project documentation |
| QUICKSTART.md | 5-minute getting started guide |
| CONTRIBUTING.md | Development guidelines |
| CHANGELOG.md | Version history |
| LICENSE | MIT license |
| PROJECT-STRUCTURE.md | This file |

### ⚙️ Configuration Files
| File | Purpose |
|------|---------|
| .gitignore | Git ignore patterns |
| Dockerfile.test | Multi-distro test container |

### 🔧 Executable Scripts
| Path | Purpose | Lines | Functions |
|------|---------|-------|-----------|
| bin/pgp-smarty | Enhanced main script | ~800 | 25+ |
| bin/setup-pgp-javacard.sh | Original automation | 662 | 23 |
| bin/setup-pgp-javacard-safe.sh | Safe checker | ~200 | 10 |
| bin/generate-keys-local.sh | Local keygen | ~400 | 8 |

### 📚 Library Files
| Path | Purpose | Exports |
|------|---------|---------|
| lib/lib-keygen.sh | Key operations | 5 functions |

### 🧪 Test Files
| Path | Tests | Duration |
|------|-------|----------|
| tests/test-runner.sh | 36 core tests | ~5s |
| tests/advanced-tests.sh | 14 integration tests | ~3s |
| tests/run-tests.sh | Master runner | ~8s |

---

## Usage Patterns

### Quick Start
```bash
# Check card (safe)
sudo bin/setup-pgp-javacard-safe.sh

# Full setup
sudo bin/setup-pgp-javacard.sh
```

### Development
```bash
# Source libraries
source lib/lib-keygen.sh

# Run tests
tests/run-tests.sh
```

### Testing
```bash
# All tests
./tests/run-tests.sh

# Individual suites
./tests/test-runner.sh
./tests/advanced-tests.sh
```

---

## File Size Summary

```
Total Size: ~115 KB

Executables (bin/):     ~42 KB
Libraries (lib/):       ~18 KB
Tests (tests/):         ~35 KB
Documentation (docs/):  ~58 KB
Root docs:              ~45 KB
Configuration:          ~3 KB
```

---

## Maintenance

### Adding New Scripts
- **Executables**: → `/bin/`
- **Libraries**: → `/lib/`
- **Tests**: → `/tests/`

### Adding Documentation
- **User guides**: → `/docs/`
- **API docs**: → `/docs/api/` (future)
- **Examples**: → `/examples/`

### Version Control
- Update `CHANGELOG.md` for all changes
- Follow semantic versioning
- Tag releases: `git tag v1.0.0`

---

## Standards Followed

✅ **FHS** (Filesystem Hierarchy Standard) inspired
✅ **XDG Base Directory** for temporary files
✅ **Semantic Versioning** for releases
✅ **Keep a Changelog** format
✅ **Conventional Commits** for git messages
✅ **MIT License** for open source

---

Last Updated: 2025-09-29
