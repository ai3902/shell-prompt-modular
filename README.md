# shell-prompt-modular

Modular bash prompt. One loader, one YAML config, one function per segment.

```
git clone https://github.com/ai3902/shell-prompt-modular ~/.config/shell-prompt
```

Source the entry point from `~/.bashrc`:

```
. ~/.config/shell-prompt/.bashrc
```

Segments run in the order listed under `segments:` in `config/prompt.yml`:
`exit`, `git`, `cwd`. Colours, separator, and the prompt symbol live in the
same file. `git` shows the branch, a `*` for dirty trees, and a stash count.
Drop a segment name from the list to disable it; unknown names are ignored.

Tests: `bash tests/run.sh`.
