#!/bin/bash
#
# lib-keygen.sh
# Key generation library for PGP-Smarty
#

# Generate keys locally with full automation
generate_keys_local_automated() {
    local user_name="$1"
    local user_email="$2"
    local user_comment="${3:-}"
    local curve="${4:-nistp256}"
    local expiry="${5:-0}"  # 0 = no expiry
    local passphrase="${6:-}"  # Empty = no passphrase

    print_info "Generating keys locally (automated batch mode)..."
    print_info "User: $user_name <$user_email>"
    print_info "Curve: $curve"
    print_info "Expiry: $expiry"

    mkdir -p "$EXPORT_PATH"

    # Map curve names to GPG batch format
    local gpg_curve
    case $curve in
        nistp256) gpg_curve="nistp256" ;;
        nistp384) gpg_curve="nistp384" ;;
        nistp521) gpg_curve="nistp521" ;;
        brainpoolp256r1) gpg_curve="brainpoolP256r1" ;;
        brainpoolp384r1) gpg_curve="brainpoolP384r1" ;;
        brainpoolp512r1) gpg_curve="brainpoolP512r1" ;;
        ed25519) gpg_curve="ed25519" ;;
        cv25519) gpg_curve="cv25519" ;;
        *) gpg_curve="nistp256" ;;
    esac

    # Build user ID
    local user_id="$user_name"
    if [[ -n "$user_comment" ]]; then
        user_id="$user_name ($user_comment)"
    fi
    user_id="$user_id <$user_email>"

    print_info "Creating batch key generation config..."

    # Create GPG batch file
    local batch_file="${TEMP_DIR}/batch-keygen.txt"

    if [[ -n "$passphrase" ]]; then
        cat > "$batch_file" << EOF
%echo Generating PGP keys with passphrase protection
Key-Type: ECDSA
Key-Curve: $gpg_curve
Key-Usage: sign cert
Subkey-Type: ECDH
Subkey-Curve: $gpg_curve
Subkey-Usage: encrypt
Name-Real: $user_name
Name-Email: $user_email
${user_comment:+Name-Comment: $user_comment}
Expire-Date: $expiry
Passphrase: $passphrase
%commit
%echo Done
EOF
    else
        cat > "$batch_file" << EOF
%echo Generating PGP keys without passphrase
%no-protection
Key-Type: ECDSA
Key-Curve: $gpg_curve
Key-Usage: sign cert
Subkey-Type: ECDH
Subkey-Curve: $gpg_curve
Subkey-Usage: encrypt
Name-Real: $user_name
Name-Email: $user_email
${user_comment:+Name-Comment: $user_comment}
Expire-Date: $expiry
%commit
%echo Done
EOF
    fi

    print_info "Generating master key and encryption subkey..."

    if ! gpg --batch --gen-key "$batch_file" 2>&1 | tee "${TEMP_DIR}/keygen.log"; then
        print_error "Key generation failed"
        cat "${TEMP_DIR}/keygen.log"
        return 1
    fi

    # Get the key ID that was just created
    local key_id=$(gpg --list-secret-keys --with-colons "$user_email" | grep '^sec' | head -1 | cut -d: -f5)

    if [[ -z "$key_id" ]]; then
        print_error "Could not determine generated key ID"
        return 1
    fi

    print_success "Master key generated: $key_id"

    # Add signing subkey
    print_info "Adding signing subkey..."
    if [[ -n "$passphrase" ]]; then
        echo "$passphrase" | gpg --batch --yes --passphrase-fd 0 \
            --quick-add-key "$key_id" ecdsa "$gpg_curve" sign "$expiry" 2>&1 | tee -a "${TEMP_DIR}/keygen.log"
    else
        gpg --batch --yes --passphrase '' \
            --quick-add-key "$key_id" ecdsa "$gpg_curve" sign "$expiry" 2>&1 | tee -a "${TEMP_DIR}/keygen.log"
    fi

    # Add authentication subkey
    print_info "Adding authentication subkey..."
    if [[ -n "$passphrase" ]]; then
        echo "$passphrase" | gpg --batch --yes --passphrase-fd 0 \
            --quick-add-key "$key_id" ecdsa "$gpg_curve" auth "$expiry" 2>&1 | tee -a "${TEMP_DIR}/keygen.log"
    else
        gpg --batch --yes --passphrase '' \
            --quick-add-key "$key_id" ecdsa "$gpg_curve" auth "$expiry" 2>&1 | tee -a "${TEMP_DIR}/keygen.log"
    fi

    print_success "All keys generated successfully"

    # Create backups
    print_info "Creating encrypted backups..."

    local master_backup="${EXPORT_PATH}/pgp-master-${key_id}-backup.asc"
    local subkeys_backup="${EXPORT_PATH}/pgp-subkeys-${key_id}-backup.asc"
    local public_backup="${EXPORT_PATH}/pgp-public-${key_id}.asc"

    gpg --armor --export-secret-keys "$key_id" > "$master_backup" || {
        print_error "Failed to backup master key"
        return 1
    }

    gpg --armor --export-secret-subkeys "$key_id" > "$subkeys_backup" || {
        print_error "Failed to backup subkeys"
        return 1
    }

    gpg --armor --export "$key_id" > "$public_backup" || {
        print_error "Failed to export public key"
        return 1
    }

    print_success "Backups created:"
    print_info "  Master + subkeys: $master_backup"
    print_info "  Subkeys only: $subkeys_backup"
    print_info "  Public key: $public_backup"

    echo "$key_id" > "${TEMP_DIR}/generated_key_id.txt"

    print_success "Local key generation complete"
    return 0
}

# Transfer keys to card (semi-automated - requires PINs)
transfer_keys_to_card() {
    local key_id="$1"

    print_info "Transferring keys to smartcard..."
    print_warning "This will MOVE private keys from computer to card"
    print_warning "Keys will remain in the backup files you created"

    echo ""
    print_info "You will need to:"
    print_info "  1. Enter your key passphrase (if set)"
    print_info "  2. Enter Admin PIN (default: 12345678)"
    print_info "  3. Confirm each key transfer"
    echo ""

    print_info "Creating automated transfer script..."

    # Get subkey IDs
    local subkeys=$(gpg --list-secret-keys --with-colons "$key_id" | grep '^ssb' | cut -d: -f5)
    local subkey_array=($subkeys)

    if [[ ${#subkey_array[@]} -lt 3 ]]; then
        print_error "Expected 3 subkeys, found ${#subkey_array[@]}"
        return 1
    fi

    local sig_key="${subkey_array[0]}"
    local enc_key="${subkey_array[1]}"
    local auth_key="${subkey_array[2]}"

    print_info "Subkeys identified:"
    print_info "  Signing: $sig_key"
    print_info "  Encryption: $enc_key"
    print_info "  Authentication: $auth_key"

    # Create expect script for automation
    local transfer_script="${TEMP_DIR}/transfer.exp"

    cat > "$transfer_script" << 'EXPECTEOF'
#!/usr/bin/expect -f
set timeout 60
set key_id [lindex $argv 0]

spawn gpg --edit-key $key_id

# Select first subkey (signing)
expect "gpg>" { send "key 1\r" }

expect "gpg>" { send "keytocard\r" }
expect "Your selection?" { send "1\r" }

# Deselect and select second subkey (encryption)
expect "gpg>" { send "key 1\r" }
expect "gpg>" { send "key 2\r" }

expect "gpg>" { send "keytocard\r" }
expect "Your selection?" { send "2\r" }

# Deselect and select third subkey (authentication)
expect "gpg>" { send "key 2\r" }
expect "gpg>" { send "key 3\r" }

expect "gpg>" { send "keytocard\r" }
expect "Your selection?" { send "3\r" }

expect "gpg>" { send "save\r" }
expect eof
EXPECTEOF

    chmod +x "$transfer_script"

    # Check if expect is available
    if command -v expect &>/dev/null; then
        print_info "Using expect for automated transfer..."
        expect "$transfer_script" "$key_id" || {
            print_warning "Expect script failed, falling back to manual"
            manual_transfer "$key_id"
            return $?
        }
    else
        print_warning "expect not installed, using manual transfer"
        manual_transfer "$key_id"
        return $?
    fi

    print_success "Keys transferred to card"
    return 0
}

# Manual key transfer (interactive)
manual_transfer() {
    local key_id="$1"

    print_info "Manual transfer mode"
    print_info "Commands you'll need to enter:"
    echo ""
    echo "  key 1       # Select signing subkey"
    echo "  keytocard   # Transfer it"
    echo "  1           # Signature key slot"
    echo ""
    echo "  key 1       # Deselect"
    echo "  key 2       # Select encryption subkey"
    echo "  keytocard   # Transfer it"
    echo "  2           # Encryption key slot"
    echo ""
    echo "  key 2       # Deselect"
    echo "  key 3       # Select auth subkey"
    echo "  keytocard   # Transfer it"
    echo "  3           # Authentication key slot"
    echo ""
    echo "  save        # Save and quit"
    echo ""

    read -p "Press Enter to start interactive transfer..."

    gpg --edit-key "$key_id" || {
        print_error "Manual transfer failed"
        return 1
    }

    return 0
}

# Verify keys are on card
verify_card_keys() {
    print_info "Verifying keys on card..."

    if ! gpg --card-status | grep -q "Signature key"; then
        print_error "No keys found on card"
        return 1
    fi

    local sig_key=$(gpg --card-status | grep "Signature key" | grep -oP '[A-F0-9]{40}')
    local enc_key=$(gpg --card-status | grep "Encryption key" | grep -oP '[A-F0-9]{40}')
    local auth_key=$(gpg --card-status | grep "Authentication key" | grep -oP '[A-F0-9]{40}')

    if [[ -n "$sig_key" ]] && [[ -n "$enc_key" ]] && [[ -n "$auth_key" ]]; then
        print_success "All 3 keys verified on card"
        print_info "  Signature: $sig_key"
        print_info "  Encryption: $enc_key"
        print_info "  Authentication: $auth_key"
        return 0
    else
        print_warning "Some keys missing from card"
        return 1
    fi
}

# Cleanup local secret keys (keep backups)
cleanup_local_keys() {
    local key_id="$1"
    local keep_master="${2:-yes}"

    print_warning "Cleaning up local secret keys..."
    print_info "Backups are preserved in $EXPORT_PATH"

    if [[ "$keep_master" == "no" ]]; then
        print_info "Removing ALL secret keys (master + subkeys)..."
        gpg --batch --yes --delete-secret-keys "$key_id" || {
            print_warning "Could not delete secret keys"
            return 1
        }
        print_success "All secret keys removed from local keyring"
    else
        print_info "Removing subkey stubs only (keeping master)..."
        # Subkeys are already stubs after keytocard, just info
        print_info "Subkeys are now stubs pointing to card"
    fi

    return 0
}

# Export this file can be sourced
export -f generate_keys_local_automated
export -f transfer_keys_to_card
export -f manual_transfer
export -f verify_card_keys
export -f cleanup_local_keys