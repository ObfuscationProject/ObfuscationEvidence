/* Layout and numbering of the Linux interface ioctls and the UDP socket
 * options as musl 1.2.5 declares them; must agree with the kernel's
 * ok/abi/linux_interface_ioctl.hpp and ok/abi/linux_tcp_data.hpp. */
#include <stddef.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <net/if.h>
#include <net/if_arp.h>
#include <net/route.h>
#define W (sizeof(long))
#define A(x) _Static_assert(x, #x)
A(SIOCADDRT == 0x890b); A(SIOCDELRT == 0x890c); A(SIOCGIFNAME == 0x8910); A(SIOCGIFCONF == 0x8912);
A(SIOCGIFFLAGS == 0x8913); A(SIOCSIFFLAGS == 0x8914); A(SIOCGIFADDR == 0x8915); A(SIOCSIFADDR == 0x8916);
A(SIOCGIFBRDADDR == 0x8919); A(SIOCGIFNETMASK == 0x891b); A(SIOCSIFNETMASK == 0x891c); A(SIOCGIFMTU == 0x8921);
A(SIOCGIFHWADDR == 0x8927); A(SIOCGIFINDEX == 0x8933); A(SIOCGIFDSTADDR == 0x8917); A(SIOCSIFDSTADDR == 0x8918);
A(SIOCSIFBRDADDR == 0x891a); A(SIOCGIFMETRIC == 0x891d); A(SIOCSIFMETRIC == 0x891e); A(SIOCSIFMTU == 0x8922);
A(SIOCSIFHWADDR == 0x8924);
A(IFF_UP == 1 && IFF_BROADCAST == 2 && IFF_RUNNING == 0x40 && IFF_MULTICAST == 0x1000);
A(RTF_UP == 1 && RTF_GATEWAY == 2 && RTF_HOST == 4 && RTF_REJECT == 0x200);
A(ARPHRD_ETHER == 1 && IFNAMSIZ == 16);
A(sizeof(struct ifreq) == 16 + (W == 8 ? 24 : 16));
A(offsetof(struct ifreq, ifr_addr) == 16 && offsetof(struct ifreq, ifr_flags) == 16);
A(offsetof(struct ifreq, ifr_ifindex) == 16 && offsetof(struct ifreq, ifr_mtu) == 16 && offsetof(struct ifreq, ifr_hwaddr) == 16);
A(sizeof(struct ifconf) == 2 * W && offsetof(struct ifconf, ifc_buf) == W);
A(sizeof(struct rtentry) == (W == 8 ? 120 : 84));
A(offsetof(struct rtentry, rt_dst) == W && offsetof(struct rtentry, rt_gateway) == W + 16);
A(offsetof(struct rtentry, rt_genmask) == W + 32 && offsetof(struct rtentry, rt_flags) == W + 48);
A(offsetof(struct rtentry, rt_metric) == (W == 8 ? 80 : 64) && offsetof(struct rtentry, rt_dev) == (W == 8 ? 88 : 68));
#if defined(__mips__)
A(SOL_SOCKET == 0xffff && SO_BROADCAST == 0x20);
#else
A(SOL_SOCKET == 1 && SO_BROADCAST == 6);
#endif
#include <netinet/udp.h>
A(SO_BINDTODEVICE == 25 && SOL_UDP == 17);
int interface_ioctl_probe;
