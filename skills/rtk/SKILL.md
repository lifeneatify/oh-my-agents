---
name: rtk
description: Run noisy dev commands through rtk so their output stays short.
---

# RTK

Use `rtk` when it is on `PATH`. It is a filter for command output, not a second git or npm.

- Run `rtk gain` and `rtk proxy <cmd>` directly.
- Other dev commands go through the RTK hook magpie installs. Do not wrap a command in `rtk` yourself when that hook is already active.
- If `rtk gain` fails, the binary on `PATH` may be Rust Type Kit (`reachingforthejack/rtk`) instead of RTK. Say so instead of retrying.
