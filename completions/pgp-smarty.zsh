#compdef pgp-smarty setup-pgp-javacard.sh generate-keys-local.sh setup-pgp-javacard-safe.sh

# Zsh completion for pgp-smarty and related scripts
#
# Installation:
#   mkdir -p ~/.zsh/completions
#   cp completions/pgp-smarty.zsh ~/.zsh/completions/_pgp-smarty
#   Add to ~/.zshrc: fpath=(~/.zsh/completions $fpath)
#   Run: compinit
#

_pgp_smarty() {
    local -a curves keygen_modes
    curves=(
        'nistp256:NIST P-256 curve'
        'nistp384:NIST P-384 curve'
        'nistp521:NIST P-521 curve'
        'brainpoolp256r1:Brainpool P256r1 curve'
        'brainpoolp384r1:Brainpool P384r1 curve'
        'brainpoolp512r1:Brainpool P512r1 curve'
        'ed25519:Ed25519 curve (requires JavaCard 3.1+)'
        'cv25519:Curve25519 (requires JavaCard 3.1+)'
    )

    keygen_modes=(
        'ask:Prompt user to choose (default)'
        'oncard:Generate keys on card (no backup)'
        'local:Generate locally with backup'
    )

    _arguments -C \
        '--skip-deps[Skip dependency installation]' \
        '--no-revoke[Skip revocation certificate generation]' \
        '--export-path[Directory for key export]:path:_directories' \
        '--reset-only[Only reset card to factory defaults]' \
        '--curve[ECC curve to use]:curve:->curves' \
        '--keygen[Key generation mode]:mode:->keygen' \
        '--verbose[Enable verbose output]' \
        '(- *)'{-h,--help}'[Show help message]'

    case $state in
        curves)
            _describe 'ECC curves' curves
            ;;
        keygen)
            _describe 'key generation modes' keygen_modes
            ;;
    esac
}

_setup_pgp_javacard() {
    local -a curves
    curves=(
        'nistp256:NIST P-256 curve'
        'nistp384:NIST P-384 curve'
        'nistp521:NIST P-521 curve'
        'brainpoolp256r1:Brainpool P256r1 curve'
        'brainpoolp384r1:Brainpool P384r1 curve'
        'brainpoolp512r1:Brainpool P512r1 curve'
    )

    _arguments -C \
        '--skip-deps[Skip dependency installation]' \
        '--no-revoke[Skip revocation certificate generation]' \
        '--export-path[Directory for key export]:path:_directories' \
        '--reset-only[Only reset card to factory defaults]' \
        '--curve[ECC curve to use]:curve:->curves' \
        '--verbose[Enable verbose output]' \
        '(- *)'{-h,--help}'[Show help message]'

    case $state in
        curves)
            _describe 'ECC curves' curves
            ;;
    esac
}

_generate_keys_local() {
    local -a curves cleanup_modes expiry_examples
    curves=(
        'nistp256:NIST P-256 curve'
        'nistp384:NIST P-384 curve'
        'nistp521:NIST P-521 curve'
        'brainpoolp256r1:Brainpool P256r1 curve'
        'brainpoolp384r1:Brainpool P384r1 curve'
        'brainpoolp512r1:Brainpool P512r1 curve'
    )

    cleanup_modes=(
        'ask:Ask user (default)'
        'stubs:Keep master, subkeys as stubs'
        'all:Remove all local secret keys'
        'none:Keep everything local'
    )

    expiry_examples=(
        '0:No expiration'
        '1y:1 year'
        '2y:2 years'
        '6m:6 months'
        '90d:90 days'
        '2025-12-31:Specific date'
    )

    _arguments -C \
        '--name[Your real name]:name:' \
        '--email[Your email address]:email:' \
        '--comment[Key comment (optional)]:comment:' \
        '--curve[ECC curve]:curve:->curves' \
        '--expiry[Key expiration]:duration:->expiry' \
        '--passphrase[Passphrase for key]:passphrase:' \
        '--no-transfer[Don'\''t transfer to card]' \
        '--cleanup[Cleanup mode]:mode:->cleanup' \
        '--skip-card-check[Don'\''t verify card before transfer]' \
        '--export-path[Export directory]:path:_directories' \
        '(- *)'{-h,--help}'[Show help message]'

    case $state in
        curves)
            _describe 'ECC curves' curves
            ;;
        cleanup)
            _describe 'cleanup modes' cleanup_modes
            ;;
        expiry)
            _describe 'expiry examples' expiry_examples
            ;;
    esac
}

_setup_pgp_javacard_safe() {
    _arguments '(- *)'{-h,--help}'[Show help message]'
}

# Determine which command is being completed
case "$service" in
    pgp-smarty)
        _pgp_smarty "$@"
        ;;
    setup-pgp-javacard.sh)
        _setup_pgp_javacard "$@"
        ;;
    generate-keys-local.sh)
        _generate_keys_local "$@"
        ;;
    setup-pgp-javacard-safe.sh)
        _setup_pgp_javacard_safe "$@"
        ;;
esac