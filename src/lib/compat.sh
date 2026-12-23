# Common vars
#set -e -o pipefail
#shopt -s extglob
#export LC_ALL=C

[ "$(id -u)" -eq 0 ] || die "Запускайте от root."

write_client_conf() {
  local f="$1" priv="$2" addr="$3" psk="$4" dns="$5" mtu="$6" ep="${7:-}" srv_pub
  srv_pub=$(conf_iface_get PrivateKey | awg pubkey) || return 1
  {
    echo "[Interface]"
    echo "PrivateKey = $priv"
    echo "Address = $addr"
    echo "DNS = $dns"
    echo "MTU = $mtu"
    server_params
    i_lines_block
    echo ""
    echo "[Peer]"
    echo "PublicKey = $srv_pub"
    echo "PresharedKey = $psk"
    echo "Endpoint = ${ep:-$(entry_direct)}"
    echo "AllowedIPs = 0.0.0.0/0"
    echo "PersistentKeepalive = $(keepalive_for "$(server_proto)")"
  } | write_file "$f" 600
}
readonly -f write_client_conf
export -f write_client_conf


conf_uplink() {
  [[ -f "$SERVER_CONF" ]] || return 1
#  sed -nE 's/^PostUp *=.*POSTROUTING -s [^ ]+ -o ([^ ]+) -j MASQUERADE.*/\1/p' "$SERVER_CONF" | head -1 | grep .
}
readonly -f conf_uplink
export -f conf_uplink

proto_why() {  # версия
  local key=HeaderProtectionKey fam
  [[ "$1" == 3.1 ]] && key=RandomTrailers
  command -v ${awg} &>/dev/null || { echo components; return 0; }
  grep -qa "$key" "$(command -v ${awg})" || { echo tools; return 0; }
  fam=$(tag_family "$(mod_tag)")
  if [[ -n "$fam" ]] && [[ "$fam" == 2.0 || ( "$1" == 3.1 && "$fam" == 3.0 ) ]]; then echo module; return 0; fi
  echo check
}
readonly -f proto_why
export -f proto_why
