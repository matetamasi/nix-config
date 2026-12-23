dev=nixos   # or nixos
enc() { age -R <(nix eval --raw --file secrets.nix "\"$1\".publicKeys" --apply 'builtins.concatStringsSep "\n"') -o "$1"; }
d=$(mktemp -d /dev/shm/st-gen.XXXXXX)
nix shell nixpkgs#syncthing -c syncthing generate --config "$d" --data "$d" | grep -i 'device id'
nix shell nixpkgs#age -c bash -c "$(declare -f enc); enc syncthing-$dev-cert.age < $d/cert.pem; enc syncthing-$dev-key.age < $d/key.pem"
rm -rf "$d"
