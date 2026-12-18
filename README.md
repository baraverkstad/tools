# Tools & Utilities

A small collection of command-line tools and utilities.

## git-uptodate

Prints branch, stash, and working tree status for one or more repositories.

```bash
git uptodate [<dir>...]
```

Example output:

<pre>
──── tools ─────────────────────────────────────────────────
<span style="color:red;font-weight:bold">[!]</span> 2 staged, 1 modified file(s)
<span style="color:green;font-weight:bold">• main</span>                <span style="color:gray">--> origin/main                            [0 ahead, 0 behind]</span>
<span style="color:gray">• c9fa1977f2b0         @ /tmp/tools-detached</span>
</pre>

### Install via Homebrew

```bash
brew tap baraverkstad/tools https://github.com/baraverkstad/tools
brew install git-uptodate
```

Optionally create a git alias in `~/.gitconfig`:

```ini
[alias]
    up = uptodate
```

### Manual install

```bash
DIR=~/.local/bin
MAN=~/.local/share/man/man1
URL=https://raw.githubusercontent.com/baraverkstad/tools/main
mkdir -p $DIR $MAN
curl -o $DIR/git-uptodate $URL/bin/git-uptodate
curl -o $MAN/git-uptodate.1 $URL/man/git-uptodate.1
chmod +x $DIR/git-uptodate
```

Update your `PATH`/`MANPATH` if needed in `~/.zshrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
export MANPATH="$HOME/.local/share/man:$MANPATH"
```

## frontmatter

Prints the YAML front-matter block from files or recursively searched
directories. Use `-` once to read standard input.

```bash
frontmatter [options] <file|dir>...
```

### Options

| Flag                    | Description                                                  |
| ----------------------- | ------------------------------------------------------------ |
| `-h`, `--help`          | Show usage information                                       |
| `--check`               | Check for complete front-matter without printing it          |
| `--strip`               | Print documents without front-matter                         |
| `--fields title,status` | Select and order fields                                      |
| `--get title`           | Print one field value as raw YAML                            |
| `--summary`             | Compact table output                                         |
| `--titles`              | Infer a missing title from the first line beginning with `#` |

`--check` and `--strip` cannot be combined with other options. For `--check`,
exit status 0 means every input has a complete block, 1 means a block is
missing, and 2 means an error occurred. Without `--check`, files without
front-matter are skipped; `--strip` passes explicitly named files through.

### Example output

Single file:

<pre>
$ frontmatter post.md
title: My Post
date: 2026-05-31
</pre>

Directory with `--titles`:

<pre>
$ frontmatter --titles src/
==> src/index.md <==
drafted: 2026-05-31
status: active
title: My Notes
</pre>

Directory with `--summary --titles`:

<pre>
$ frontmatter --summary --titles src/
file             drafted     status    title
src/index.md     2026-05-31  active    My Notes
src/outliner.md  2026-04-19  active    Outliner
</pre>

Select fields, remove front-matter, or check a stream:

```bash
frontmatter --summary --titles --fields title,status src/
frontmatter --strip post.md
cat post.md | frontmatter --check -
```

See `man frontmatter` for details and exit statuses.

### Install via Homebrew

```bash
brew tap baraverkstad/tools https://github.com/baraverkstad/tools
brew install frontmatter
```

### Manual install

```bash
DIR=~/.local/bin
MAN=~/.local/share/man/man1
URL=https://raw.githubusercontent.com/baraverkstad/tools/main
mkdir -p $DIR $MAN
curl -o $DIR/frontmatter $URL/bin/frontmatter
curl -o $MAN/frontmatter.1 $URL/man/frontmatter.1
chmod +x $DIR/frontmatter
```

Update your `PATH`/`MANPATH` if needed in `~/.zshrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
export MANPATH="$HOME/.local/share/man:$MANPATH"
```
