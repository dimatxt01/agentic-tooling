# Source

Vendored unchanged from https://github.com/rand/cc-polymath/tree/383811982aac4e98481e10e9da8c759b7576a9a4/skills/anti-slop
(listed on mcpmarket.com as "anti-slop-content-code-quality").

Left out:
- upstream `README.md`;
- `CLAUDE_MD_UPDATES.md`: it proposes edits to CLAUDE.md, and our working agreement is ours;
- `scripts/clean_slop.py`: `--save` collapses every run of spaces (breaks indentation in code and YAML), rewrites
  capitalisation, and overwrites its single `.backup` on a second run. SKILL.md still mentions it; agents will find it
  missing and should clean by hand using `references/`. `detect_slop.py` is read-only and kept.

To update: re-fetch the same files at a newer commit, review the diff, bump the SHA above.

## License (MIT)

Copyright (c) 2025 rand

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
