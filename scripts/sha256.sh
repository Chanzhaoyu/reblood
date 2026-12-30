# Shared by the Bash build and verification scripts. shasum defaults to SHA-1.
sha256() {
    if command -v sha256sum >/dev/null; then
        sha256sum "$@"
    else
        shasum -a 256 "$@"
    fi
}
