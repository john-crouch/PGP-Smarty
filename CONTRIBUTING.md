# Contributing to PGP-Smarty

Thank you for your interest in contributing to PGP-Smarty!

## Project Structure

```
PGP-Smarty/
├── bin/                    # Executable scripts
│   ├── pgp-smarty          # Main script (enhanced version)
│   ├── setup-pgp-javacard.sh      # Original main script
│   ├── setup-pgp-javacard-safe.sh # Safe read-only checker
│   └── generate-keys-local.sh     # Local key generation
├── lib/                    # Shared libraries
│   └── lib-keygen.sh       # Key generation functions
├── tests/                  # Test suite
│   ├── run-tests.sh        # Master test runner
│   ├── test-runner.sh      # Core tests
│   └── advanced-tests.sh   # Integration tests
├── docs/                   # Documentation
│   ├── TESTING.md          # Testing guide
│   ├── TEST-RESULTS.md     # Latest test results
│   └── TESTING-SUMMARY.txt # Quick summary
├── examples/               # Usage examples (future)
├── .tmp/                   # Temporary files (gitignored)
├── .github/                # GitHub specific files (future)
├── Dockerfile.test         # Test container
└── README.md               # Main documentation
```

## Development Guidelines

### Code Style

- Use `bash` (not `sh`)
- Enable strict mode: `set -e`, `set -u`
- Use functions for modularity
- Add comments for complex logic
- Follow existing naming conventions

### Testing

Before submitting PR:

```bash
# Run all tests
./tests/run-tests.sh

# Test on multiple distributions (if possible)
docker build -f Dockerfile.test --target ubuntu-test .
```

### Commit Messages

Follow conventional commits:

```
feat: add support for Ed25519 curves
fix: correct PIN validation logic
docs: update installation instructions
test: add curve validation tests
refactor: split key generation into library
```

### Pull Request Process

1. Fork the repository
2. Create feature branch (`git checkout -b feature/my-feature`)
3. Make changes with tests
4. Run test suite
5. Update documentation
6. Submit PR with clear description

## Areas for Contribution

### High Priority
- [ ] Full automation for key transfer (expect-based)
- [ ] Support for additional JavaCard types
- [ ] CI/CD pipeline setup
- [ ] Windows support (WSL)

### Medium Priority
- [ ] Interactive TUI for setup
- [ ] Key backup encryption improvements
- [ ] Multi-card support
- [ ] Batch operations

### Documentation
- [ ] Video tutorials
- [ ] More usage examples
- [ ] Troubleshooting guide expansion
- [ ] Translation to other languages

## Testing Requirements

All contributions must include:

1. **Tests**: Add tests for new functionality
2. **Documentation**: Update README/docs as needed
3. **Compatibility**: Test on at least one Linux distribution
4. **No Breaking Changes**: Maintain backward compatibility

## Security Considerations

When contributing:

- Never hardcode PINs, passwords, or keys
- Use secure random generation
- Validate all user input
- Test error handling paths
- Document security implications

## Getting Help

- Open an issue for bugs
- Discussions for questions
- Reference existing code for style

## License

By contributing, you agree that your contributions will be licensed under the same license as the project.

Thank you for contributing! 🎉