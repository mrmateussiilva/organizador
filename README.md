# Download Organizer

A fast CLI tool written in Zig that organizes files by file type using multithreading and TOML configuration.

## Features

- **Multithreading**: Uses worker pool (CPU count + 1 workers) for parallel file operations
- **TOML Configuration**: Customizable file type mappings via `organizer.toml`
- **Watch Mode**: Continuously monitors directory for new files
- **Dry-run Mode**: Preview actions without moving files
- **Automatic Renaming**: Handles filename conflicts (file_1.txt, file_2.txt)
- **No Dependencies**: Uses only Zig's standard library

## Installation

```bash
zig build
```

## Usage

### Basic usage (uses ~/Downloads):

```bash
zig build run
```

### Specify a custom directory:

```bash
zig build run -- ~/Downloads
```

### Dry-run mode (preview only):

```bash
zig build run -- ~/Downloads --dry-run
```

### Watch mode (auto-organize new files):

```bash
zig build run -- ~/Downloads --watch
```

### Custom configuration:

```bash
zig build run -- ~/Downloads --config my-config.toml
```

## Configuration

Edit `organizer.toml` to customize file type mappings:

```toml
[video]
extensions = ["mp4", "mkv", "avi", "mov", "webm", "flv"]

[imagem]
extensions = ["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg"]

[documento]
extensions = ["pdf", "doc", "docx", "txt", "xls", "xlsx", "ppt", "pptx", "csv"]

[audio]
extensions = ["mp3", "wav", "flac", "aac", "ogg", "m4a"]

[arquivo]
extensions = ["zip", "rar", "7z", "tar", "gz"]
```

Format: `[category_name]` → `extensions = ["ext1", "ext2", ...]`

## Example

Before:
```
Downloads/
  filme.mp4
  foto.png
  documento.pdf
  musica.mp3
  planilha.xlsx
```

After:
```
Downloads/
  video/filme.mp4
  imagem/foto.png
  documento/documento.pdf
  documento/planilha.xlsx
  audio/musica.mp3
```

## Output Format

```
[INFO] filename.mp4 -> video/
[DRY] filename.png -> imagem/  (dry-run mode)
[INFO] Watching /home/user/Downloads for changes...  (watch mode)
```

## CLI Flags

| Flag | Description |
|------|-------------|
| `--dry-run` | Preview actions without moving files |
| `--watch` | Monitor directory continuously |
| `--config <file>` | Use custom TOML config file |

## Requirements

- Zig 0.15.2

## License

MIT
