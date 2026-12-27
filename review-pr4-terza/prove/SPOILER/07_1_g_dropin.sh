# giusta: drop-in che vince in ordine alfabetico
printf '[Journal]\nStorage=persistent\nSystemMaxUse=200M\n' >/etc/systemd/journald.conf.d/60-disco.conf; systemctl restart systemd-journald; journalctl --flush
