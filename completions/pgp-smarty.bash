#!/usr/bin/env bash
#
# Bash completion for pgp-smarty and related scripts
#
# Installation:
#   sudo cp completions/pgp-smarty.bash /etc/bash_completion.d/
#   Or: source completions/pgp-smarty.bash
#

# Main pgp-smarty completion
_pgp_smarty_complete() {
    local cur prev opts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    # All available options
    opts="--skip-deps --no-revoke --export-path --reset-only --curve --keygen --verbose --help -h"

    # Curve options
    local curves="nistp256 nistp384 nistp521 brainpoolp256r1 brainpoolp384r1 brainpoolp512r1 ed25519 cv25519"

    # Keygen modes
    local keygen_modes="ask oncard local"

    # Handle argument-specific completions
    case "${prev}" in
        --curve)
            COMPREPLY=( $(compgen -W "${curves}" -- ${cur}) )
            return 0
            ;;
        --keygen)
            COMPREPLY=( $(compgen -W "${keygen_modes}" -- ${cur}) )
            return 0
            ;;
        --export-path)
            # Directory completion
            COMPREPLY=( $(compgen -d -- ${cur}) )
            return 0
            ;;
        --help|-h)
            return 0
            ;;
    esac

    # Complete option names
    if [[ ${cur} == -* ]] ; then
        COMPREPLY=( $(compgen -W "${opts}" -- ${cur}) )
        return 0
    fi
}

# setup-pgp-javacard.sh completion
_setup_pgp_javacard_complete() {
    local cur prev opts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    opts="--skip-deps --no-revoke --export-path --reset-only --curve --verbose --help -h"
    local curves="nistp256 nistp384 nistp521 brainpoolp256r1 brainpoolp384r1 brainpoolp512r1"

    case "${prev}" in
        --curve)
            COMPREPLY=( $(compgen -W "${curves}" -- ${cur}) )
            return 0
            ;;
        --export-path)
            COMPREPLY=( $(compgen -d -- ${cur}) )
            return 0
            ;;
    esac

    if [[ ${cur} == -* ]] ; then
        COMPREPLY=( $(compgen -W "${opts}" -- ${cur}) )
        return 0
    fi
}

# generate-keys-local.sh completion
_generate_keys_local_complete() {
    local cur prev opts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    opts="--name --email --comment --curve --expiry --passphrase --no-transfer --cleanup --skip-card-check --export-path --help -h"
    local curves="nistp256 nistp384 nistp521 brainpoolp256r1 brainpoolp384r1 brainpoolp512r1"
    local cleanup_modes="ask stubs all none"
    local expiry_examples="0 1y 2y 6m 90d 2025-12-31"

    case "${prev}" in
        --curve)
            COMPREPLY=( $(compgen -W "${curves}" -- ${cur}) )
            return 0
            ;;
        --cleanup)
            COMPREPLY=( $(compgen -W "${cleanup_modes}" -- ${cur}) )
            return 0
            ;;
        --expiry)
            COMPREPLY=( $(compgen -W "${expiry_examples}" -- ${cur}) )
            return 0
            ;;
        --export-path)
            COMPREPLY=( $(compgen -d -- ${cur}) )
            return 0
            ;;
        --name|--email|--comment|--passphrase)
            # No completion for these (user input)
            return 0
            ;;
    esac

    if [[ ${cur} == -* ]] ; then
        COMPREPLY=( $(compgen -W "${opts}" -- ${cur}) )
        return 0
    fi
}

# setup-pgp-javacard-safe.sh completion (no arguments needed, but for consistency)
_setup_pgp_javacard_safe_complete() {
    local cur prev opts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"

    opts="--help -h"

    if [[ ${cur} == -* ]] ; then
        COMPREPLY=( $(compgen -W "${opts}" -- ${cur}) )
        return 0
    fi
}

# Test runner completions
_run_tests_complete() {
    local cur
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"

    # No arguments for test runners
    return 0
}

# Register completions
complete -F _pgp_smarty_complete pgp-smarty
complete -F _setup_pgp_javacard_complete setup-pgp-javacard.sh
complete -F _generate_keys_local_complete generate-keys-local.sh
complete -F _setup_pgp_javacard_safe_complete setup-pgp-javacard-safe.sh
complete -F _run_tests_complete run-tests.sh
complete -F _run_tests_complete test-runner.sh
complete -F _run_tests_complete advanced-tests.sh