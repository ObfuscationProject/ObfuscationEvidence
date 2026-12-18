// Smoke PID 1 for SysToolchain feat/qemu-virgl, derived from the graphics-plan
// virgl probe: loads the virtio-gpu stack, queries the virtio-gpu DRM uAPI and
// prints what the guest negotiated, including the Venus capset (id 4).
#define _GNU_SOURCE
#include <drm/drm.h>
#include <drm/virtgpu_drm.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/syscall.h>
#include <unistd.h>

static const char *mods[] = {"virtio", "virtio_ring", "virtio_pci_legacy_dev", "virtio_pci_modern_dev",
                             "virtio_pci", "virtio_dma_buf", "drm", "drm_kms_helper", "drm_shmem_helper",
                             "virtio-gpu", 0};

static int param(int fd, uint64_t p, int *out)
{
    struct drm_virtgpu_getparam g = {.param = p, .value = (uint64_t)(uintptr_t)out};
    *out = -1;
    return ioctl(fd, DRM_IOCTL_VIRTGPU_GETPARAM, &g);
}

static void strings(const unsigned char *b, size_t n)
{
    size_t start = 0;
    for (size_t i = 0; i <= n; ++i) {
        int printable = i < n && b[i] >= 0x20 && b[i] < 0x7f;
        if (!printable) {
            if (i - start >= 6) printf("PROBE caps_string \"%.*s\"\n", (int)(i - start), b + start);
            start = i + 1;
        }
    }
}

int main(void)
{
    mount("devtmpfs", "/dev", "devtmpfs", 0, 0);
    mount("proc", "/proc", "proc", 0, 0);
    mount("sysfs", "/sys", "sysfs", 0, 0);
    printf("OK_LINUX_BOOT\n");
    for (int i = 0; mods[i]; ++i) {
        char path[128];
        snprintf(path, sizeof path, "/modules/%s.ko", mods[i]);
        int fd = open(path, O_RDONLY);
        long r = fd < 0 ? -1 : syscall(SYS_finit_module, fd, "", 0);
        printf("PROBE module %s %s\n", mods[i], r == 0 ? "loaded" : "failed");
        if (fd >= 0) close(fd);
    }
    sleep(2);
    int fd = open("/dev/dri/renderD128", O_RDWR);
    if (fd < 0) fd = open("/dev/dri/card0", O_RDWR);
    if (fd < 0) {
        printf("PROBE result=no-drm-node\n");
    } else {
        char name[64] = {0}, desc[128] = {0}, date[32] = {0};
        struct drm_version v = {.name_len = sizeof name - 1, .name = name, .date_len = sizeof date - 1,
                                .date = date, .desc_len = sizeof desc - 1, .desc = desc};
        ioctl(fd, DRM_IOCTL_VERSION, &v);
        printf("PROBE drm_driver=%s desc=\"%s\" version=%d.%d.%d\n", name, desc, v.version_major,
               v.version_minor, v.version_patchlevel);
        static const char *names[] = {"", "3d_features", "capset_query_fix", "resource_blob", "host_visible",
                                      "cross_device", "context_init", "supported_capset_ids"};
        int values[8] = {0};
        for (int p = 1; p <= 7; ++p) {
            int r = param(fd, p, &values[p]);
            printf("PROBE param %s=%d%s\n", names[p], values[p], r ? " (ioctl failed)" : "");
        }
        static unsigned char caps[4096];
        for (int id = 1; id <= 6; ++id) {
            if (!(values[7] & (1 << id))) continue;
            memset(caps, 0, sizeof caps);
            struct drm_virtgpu_get_caps c = {.cap_set_id = id, .cap_set_ver = id == 2 ? 2 : (id == 4 ? 0 : 1),
                                             .addr = (uint64_t)(uintptr_t)caps, .size = sizeof caps};
            int r = ioctl(fd, DRM_IOCTL_VIRTGPU_GET_CAPS, &c);
            printf("PROBE capset %d get_caps=%s\n", id, r == 0 ? "ok" : "failed");
            if (r == 0 && id == 4) {
                printf("PROBE capset 4 (venus) words:");
                for (int w = 0; w < 8; ++w) printf(" %08x", ((uint32_t *)caps)[w]);
                printf("\n");
            } else if (r == 0) {
                strings(caps, sizeof caps);
            }
        }
        printf("PROBE venus_capset=%s\n", (values[7] & (1 << 4)) ? "offered" : "absent");
        printf("PROBE result=%s\n", values[1] == 1 ? "virgl-3d" : "no-3d");
    }
    int k = open("/dev/kmsg", O_RDONLY | O_NONBLOCK);
    char line[1024];
    ssize_t n;
    while (k >= 0 && (n = read(k, line, sizeof line - 1)) > 0) {
        line[n] = 0;
        if (strstr(line, "virtio") || strstr(line, "drm") || strstr(line, "virgl"))
            printf("KMSG %s", strchr(line, ';') ? strchr(line, ';') + 1 : line);
    }
    printf("PROBE done\n");
    fflush(stdout);
    reboot(RB_POWER_OFF);
    return 0;
}
