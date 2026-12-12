Reproduction attempts for the two ppc lanes that stopped in device-matrix (dhcp-renew, dhcp-fallback),
all with the device-matrix ppc artifacts (OS 411bd82, kernel 0940a47 SDK) unless noted:
  rr-fallback-1, rr-fallback-2  --no-dhcp-server on the DHCP fixture, two at once            pass, pass
  rr-renew-1, rr-renew-2        --require-dhcp --renew on the DHCP fixture, two at once      pass, pass
  ll-1..ll-4                    --require-dhcp --renew, four at once under 22 busy host loops pass x4
  pp3                           static fixture, peer without DHCP, `/bin/netd -1; echo alive` pass (14 s, static fallback)
  pp4                           DHCP fixture rebuilt with a traced netd (poll timeouts printed), same commands: pass
pp3 and pp4 use scratch copies of scripts/test_net_services.py with custom command lists (PROBE_COMMANDS).
