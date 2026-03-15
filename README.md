# Download Organizer

A simple and fast CLI tool written in Zig that organizes files in your Downloads folder by file type.

## Features

- Automatically categorizes files by extension
- Creates organized subdirectories: video/, imagem/, documento/, audio/, arquivo/, outros/
- Handles filename conflicts with automatic renaming (file_1.txt, file_2.txt)
- Dry-run mode to preview actions without moving files
- Uses only Zig's standard library

## Installation

```bash
zig build
```

## Usage

### Basic usage (uses ~/Downloads by default):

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

## File Type Mappings

| Category | Extensions | Destination |
|----------|------------|-------------|
| Video | mp4, mkv, avi, mov, webm, flv | video/ |
| Image | png, jpg, jpeg, gif, webp, bmp, svg | imagem/ |
| Document | pdf, doc, docx, txt, rtf, odt, xls, xlsx, ppt, pptx, csv | documento/ |
| Audio | mp3, wav, flac, aac, ogg, m4a | audio/ |
| Archive | zip, rar, 7z, tar, gz | arquivo/ |
| Other | (unrecognized extensions or no extension) | outros/ |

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
  video/
    filme.mp4
  imagem/
    foto.png
  documento/
    documento.pdf
    planilha.xlsx
  audio/
    musica.mp3
```

## Output Format

```
[INFO] filename.mp4 -> video/
[DRY] filename.png -> imagem/  (dry-run mode)
```

## Requirements

- Zig 0.15.2

## License

MIT
