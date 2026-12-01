#!/usr/bin/env bash
set -euo pipefail

domain=patients-management.apertso.com
tls_dir=/data/nginx/custom/patients-management

docker exec nginx-proxy-manager certbot certonly --webroot \
  --webroot-path /data/letsencrypt-acme-challenge \
  --config-dir "$tls_dir/acme" --work-dir "$tls_dir/work" --logs-dir "$tls_dir/logs" \
  --non-interactive --agree-tos --register-unsafely-without-email \
  --keep-until-expiring --domain "$domain"

docker exec nginx-proxy-manager sh -eu -c '
  tls_dir=$1
  issued=$tls_dir/acme/live/$2
  if cmp -s "$issued/fullchain.pem" "$tls_dir/fullchain.pem"; then
    exit 0
  fi
  install -m 644 "$issued/fullchain.pem" "$tls_dir/fullchain.pem"
  install -m 600 "$issued/privkey.pem" "$tls_dir/privkey.pem"
  nginx -t
  nginx -s reload
' sh "$tls_dir" "$domain"
