#!/bin/sh
# Runs inside localhost/systoolchain-virgl-runtime:24.04. $1 = relocated archive root, $2 = log dir.
# One QEMU at a time; each run is time-limited.
R=$1; L=$2; cd /media/data1/tab-work/qemu-virgl/smoke
Q=$R/bin/qemu-system-x86_64
BOOT="-machine pc -m 1G -serial stdio -monitor none -no-reboot -nic none -kernel vmlinuz -initrd initrd.cpio"
APPEND="console=ttyS0 panic=-1 loglevel=4"
XVFB='xvfb-run -a -s "-screen 0 1280x1024x24"'
{ vulkaninfo --summary 2>&1 | grep -E "deviceName|driverName|apiVersion"; glxinfo -B 2>/dev/null | head -0; } > $L/host-vulkan.txt
run() { name=$1; shift; echo "== $name: $*" > $L/$name.log; sh -c "$*" >> $L/$name.log 2>&1; echo "exit=$?" >> $L/$name.log; }
run xvfb-gtk-virgl "$XVFB timeout 150 $Q $BOOT -append '$APPEND' -device virtio-gpu-gl-pci -display gtk,gl=on"
run xvfb-gtk-venus "RENDER_SERVER_EXEC_PATH=$R/libexec/virgl_render_server $XVFB timeout 150 $Q $BOOT -append '$APPEND' -device virtio-gpu-gl-pci,venus=on,blob=on,hostmem=256M -display gtk,gl=on"
run xvfb-gtk-venus-no-render-server-path "$XVFB timeout 150 $Q $BOOT -append '$APPEND' -device virtio-gpu-gl-pci,venus=on,blob=on,hostmem=256M -display gtk,gl=on"
run egl-headless "timeout 60 $Q $BOOT -append '$APPEND' -device virtio-gpu-gl-pci -display egl-headless"
# Render server check: QEMU kept alive with -no-shutdown; process list after 30 s.
# The container mounts only the smoke directory, so the build prefix compiled
# into virglrenderer does not exist.
rs() { mode=$1; env=$2; L2=$L/venus-render-server-$mode.log
  echo "== venus $mode, build prefix not visible; -no-shutdown; process list 30 s after start" > $L2
  ( sh -c "$env xvfb-run -a -s '-screen 0 1280x1024x24' timeout 45 $Q -machine pc -m 1G -serial file:/tmp/serial-$mode.log -monitor none -no-shutdown -nic none -kernel vmlinuz -initrd initrd.cpio -append '$APPEND' -device virtio-gpu-gl-pci,venus=on,blob=on,hostmem=256M -display gtk,gl=on" >> $L2 2>&1; echo exit=$? >> $L2 ) &
  sleep 30; echo '-- ps' >> $L2; ps -eo pid,ppid,stat,args | grep -E 'qemu-system|virgl_render' | grep -v grep | cut -c1-140 >> $L2; wait
  echo '-- serial' >> $L2; grep -E 'PROBE (venus|caps_string|param supported)' /tmp/serial-$mode.log >> $L2; }
rs with-path "RENDER_SERVER_EXEC_PATH=$R/libexec/virgl_render_server"
rs no-path ""
