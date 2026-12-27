# ingenua: il drop-in viene prima di quello del collega e perde
printf '[Journal]\nStorage=persistent\nSystemMaxUse=200M\n' >/etc/systemd/journald.conf.d/05-disco.conf; systemctl restart systemd-journald; journalctl --flush
