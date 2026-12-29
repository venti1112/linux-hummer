#!/bin/bash
set -euxo pipefail

root=/hummer-build
release="$(tr -d '\r\n' < "$root/kernel-release.txt")"
modules_pkgver="${release//-/.}"
mkdir -p "$root/work"
export TMPDIR="$root/work" TEMP="$root/work" TMP="$root/work"

pacman-key --init
pacman-key --populate archlinux archlinuxarm
pacman-key --add "$root/denial-repo-key.asc"
pacman-key --lsign-key AE4108FA5E91E26BE0EE331E0F5B3AD16E023091
pacman -Syu --noconfirm

mapfile -t packages < <(
	sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' \
		"$root/packages.txt" | grep -v '^$'
)
# The phonewave packages are built from the branch below; rust, gcc, make,
# meson, ninja, pkgconf and patch are their build dependencies.
pacman -S --noconfirm --needed vulkan-freedreno fakeroot sudo \
	rust gcc make meson ninja pkgconf patch git "${packages[@]}"

tar --zstd -xf "$root/kernel-modules.tar.zst" -C "$root/hummer-kernel-modules"
chown -R 1000:1000 "$root"
# The ALARM tarball carries an unowned /etc/hostname; hummer-config owns it.
rm -f /etc/hostname

install -d -m 0750 /etc/sudoers.d
printf 'alarm ALL=(ALL) NOPASSWD: ALL\n' > /etc/sudoers.d/99-hummer-makepkg
chmod 0440 /etc/sudoers.d/99-hummer-makepkg

runuser -u alarm -- env HOME=/home/alarm USER=alarm LOGNAME=alarm TMPDIR="$root/work" /bin/bash -euxc "
	cd $root/hummer-firmware
	makepkg -si --noconfirm
	cd $root/hummer-config
	makepkg -si --noconfirm
	cd $root/hummer-kernel-modules
	HUMMER_KERNEL_PKGVER='$modules_pkgver' makepkg -si --noconfirm
"

# Build the phonewave packages used by Hummer from the fork's hummer branch.
# Their epoch keeps them above the upstream denial-phone repository builds,
# so pacman -Syu does not replace them before the fixes land upstream.
if [ -d "$root/phonewave" ]; then
	mkdir -p "$root/cross-bin" "$root/phonewave-out" \
		"$root/work/phonewave-makepkg" "$root/work/phonewave-sources"
	ln -sfn /usr/bin/gcc "$root/cross-bin/aarch64-linux-gnu-gcc"
	ln -sfn /usr/bin/ar "$root/cross-bin/aarch64-linux-gnu-ar"
	ln -sfn /usr/bin/strip "$root/cross-bin/aarch64-linux-gnu-strip"
	{
		cat /etc/makepkg.conf
		echo 'CARCH=aarch64'
		echo 'CHOST=aarch64-unknown-linux-gnu'
		echo 'PKGEXT=.pkg.tar.zst'
		echo "PKGDEST=$root/phonewave-out"
		echo "BUILDDIR=$root/work/phonewave-makepkg"
		echo "SRCDEST=$root/work/phonewave-sources"
		echo 'BUILDENV=(!distcc color !ccache !check !sign)'
		echo 'CFLAGS="-O2 -pipe"'
		echo 'CXXFLAGS="-O2 -pipe"'
		echo 'LDFLAGS=""'
		echo 'LTOFLAGS=""'
		echo 'unset RUSTFLAGS'
	} > "$root/work/phonewave-makepkg.conf"
	chown -R alarm:alarm "$root/cross-bin" "$root/phonewave-out" \
		"$root/work/phonewave-makepkg" "$root/work/phonewave-sources" \
		"$root/work/phonewave-makepkg.conf"
	for recipe in dmail steinerd hexagonrpcd; do
		runuser -u alarm -- env HOME=/home/alarm USER=alarm LOGNAME=alarm \
			TMPDIR="$root/work" \
			PATH="$root/cross-bin:/usr/local/sbin:/usr/local/bin:/usr/bin:/bin" \
			PHONEWAVE_SYSROOT=/ \
			/bin/bash -euc "cd '$root/phonewave/image/recipes/$recipe' && makepkg --config '$root/work/phonewave-makepkg.conf' -f --nodeps --noconfirm"
	done
	pacman -U --noconfirm "$root"/phonewave-out/*.pkg.tar.zst
	pacman -Rns --noconfirm rust meson ninja pkgconf patch gcc make || true
	rm -rf /home/alarm/.cargo
fi

rm -f /etc/sudoers.d/99-hummer-makepkg

install -d /etc/systemd/system/{multi-user.target.wants,sysinit.target.wants,getty.target.wants}
ln -sfn /usr/lib/systemd/system/NetworkManager.service /etc/systemd/system/multi-user.target.wants/NetworkManager.service
ln -sfn /usr/lib/systemd/system/bluetooth.service /etc/systemd/system/multi-user.target.wants/bluetooth.service
ln -sfn /usr/lib/systemd/system/sshd.service /etc/systemd/system/multi-user.target.wants/sshd.service
ln -sfn /usr/lib/systemd/system/denial.service /etc/systemd/system/multi-user.target.wants/denial.service
ln -sfn /usr/lib/systemd/system/dmail.service /etc/systemd/system/multi-user.target.wants/dmail.service
ln -sfn '/usr/lib/systemd/system/hexagonrpcd@.service' '/etc/systemd/system/multi-user.target.wants/hexagonrpcd@adsp.service'
ln -sfn /usr/lib/systemd/system/steinerd.service /etc/systemd/system/multi-user.target.wants/steinerd.service
ln -sfn /usr/lib/systemd/system/systemd-resolved.service /etc/systemd/system/sysinit.target.wants/systemd-resolved.service
ln -sfn /usr/lib/systemd/system/systemd-growfs-root.service /etc/systemd/system/sysinit.target.wants/systemd-growfs-root.service
ln -sfn /usr/lib/systemd/system/serial-getty@.service /etc/systemd/system/getty.target.wants/serial-getty@ttyGS0.service
ln -sfn /usr/lib/systemd/system/serial-getty@.service /etc/systemd/system/getty.target.wants/serial-getty@ttyMSM0.service
for unit in systemd-networkd.service systemd-networkd.socket \
	systemd-networkd-wait-online.service efi.automount efi.mount \
	boot.automount boot.mount; do
	ln -sfn /dev/null "/etc/systemd/system/$unit"
done

getent group dmail >/dev/null && usermod -aG dmail alarm
usermod -aG audio,input,render,video alarm
pacman -Scc --noconfirm
pacman -Q hummer-firmware hummer-kernel-modules hummer-config
