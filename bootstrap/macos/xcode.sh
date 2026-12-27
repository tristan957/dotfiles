function xcode_install {
    if xcode-select -p &>/dev/null; then
        return
    fi

    xcode-select --install
}

function xcode_setup {
    xcode_install
}
