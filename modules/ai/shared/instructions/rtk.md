<!-- rtk-instructions v2 -->
# RTK (Rust Token Killer) - Token-Optimized Commands

**Prefix shell commands with `rtk`**: it filters output when it has a filter and passes
the command through unchanged when it doesn't, so it is always safe. This applies to
every command in a chain:

```bash
rtk git add . && rtk git commit -m "msg" && rtk git push
```

RTK-only commands:

```bash
rtk test <cmd>          # Any test command, failures only
rtk err <cmd>           # Errors only from any command
rtk summary <cmd>       # Smart summary of long output
rtk lint                # ESLint/Biome violations grouped
rtk read <file>         # Filtered code reading
rtk grep <pattern>      # Grouped by file; -c, -l, -L, -o, -Z run raw
rtk find <pattern>      # Grouped by directory
rtk log <file>          # Deduplicated logs with counts
rtk json <file>         # JSON structure without values
rtk deps                # Dependency overview
rtk proxy <cmd>         # Raw, unfiltered output when you need it
```
<!-- /rtk-instructions -->
