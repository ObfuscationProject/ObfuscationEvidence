OS 74a0e03 (d8fb9cc plus docs and the hosted test rename), x86_64 debug SDK of kernel main ddd5c61.
xmake artifact-test (one python3 process for the whole discovery) died twice with SIGSEGV in unrelated suites (host python3 fault; test_native_pipe_inherited_bounds passes alone, 4/4).
Each tests/tools module was then run in its own process: 152 of 153 modules exit 0; test_linux_stat_oracle runs no tests when invoked alone (rc=5).
