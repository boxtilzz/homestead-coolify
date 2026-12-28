#!/bin/bash
set -euo pipefail
base=$(realpath "$1")
mkdir -p homestead
cp base.qcow2 base.sha512 guest setup install.sh motd preseed.cfg homestead/
(cd homestead; sha256sum install.sh > SHA256SUMS)
xorriso -osirrox on -indev "$base" -extract /boot/grub/grub.cfg grub.cfg -extract /isolinux/txt.cfg txt.cfg -extract /md5sum.txt md5sum.txt
chmod u+w grub.cfg txt.cfg md5sum.txt
python3 - <<'PY'
from pathlib import Path
import hashlib
p=Path('grub.cfg');p.write_text(p.read_text().replace('menuentry ',"""menuentry 'Homestead KVM - Coolify server (manual disk confirmation)' {
 linux /install.amd/vmlinuz file=/cdrom/homestead/preseed.cfg --- quiet
 initrd /install.amd/initrd.gz
}
menuentry """,1))
p=Path('txt.cfg');p.write_text('label homestead\n menu label ^Homestead Coolify server\n kernel /install.amd/vmlinuz\n append initrd=/install.amd/initrd.gz file=/cdrom/homestead/preseed.cfg --- quiet\n'.replace('\\n','\n')+p.read_text())
p=Path('md5sum.txt');s=''.join(l for l in p.read_text().splitlines(True) if not l.endswith('./boot/grub/grub.cfg\n'))
for f in [Path('grub.cfg'),*Path('homestead').iterdir()]:s+=hashlib.md5(f.read_bytes()).hexdigest()+'  ./'+('boot/grub/' if f.name=='grub.cfg' else '')+str(f)+'\n'
p.write_text(s)
PY
xorriso -indev "$base" -outdev Homestead-KVM.iso -map homestead /homestead -map grub.cfg /boot/grub/grub.cfg -map txt.cfg /isolinux/txt.cfg -map md5sum.txt /md5sum.txt -boot_image any replay
sha256sum Homestead-KVM.iso > Homestead-KVM.iso.sha256