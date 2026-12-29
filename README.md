![Etch](brand/readme-banner.png)

```sh
etch examples/proposal.json -o proposal.pdf
etch examples/statement.json -o statement.pdf
etch examples/quote.json -o quote.pdf
cat examples/proposal.json | etch - -o proposal.pdf
```

Etch renders declarative JSON documents into crisp, multi-block PDFs—proposals,
commission statements, quotes, catalogs, and executive reports—in milliseconds,
without headless Chrome, HTML-to-PDF bridges, or multi-hundred-megabyte runtimes.

## Features

- **Branded headers & footers:** logo, title/subtitle, accent color, running header on continuation pages, page numbers (`Page k of N`), and audit footers. Overlong first-page titles/subtitles truncate with `...` instead of overflowing the page.
- **Six block types:** wrapped `text`, `kpis` stat cards, `callout` boxes, `keyvalue` grids, paginated `table` blocks, and `image` blocks.
- **Tables:** automatic pagination with repeated headers, column width fitting, wrapped cells, automatic or explicit alignment, green/red signed figures, and colored status badges.
- **Paragraph-safe breaks:** text keeps at least two lines together at every page break (no orphan/widow lines); running headers and footers flatten line breaks to spaces.
- **Embedded visuals:** PNG, JPEG, WebP, GIF, and BMP logos, charts, and thumbnails (charts are embedded as `image` blocks).
- **Strict, safe input:** strict JSON schema validation with JSON Pointer errors; malformed or unknown fields are rejected before any asset is opened or PDF is written.
- **Deterministic output:** PDF bytes are identical across repeated renders and across worker/thread counts; page compression runs in parallel batches.
- **Single native CLI binary:** built in Blood; no runtime dependencies.

## Build and test

Requires **Blood 0.0.22**. The package has one dependency, `image`, pinned in
`package.lock`.

Build the release binary (the command used by the acceptance suite):

```sh
blood build --release -o ~/.local/bin/etch
```

Run from source without installing:

```sh
blood run -- examples/proposal.json --validate
```

Check and test:

```sh
blood check
blood test
```

Benchmark (in-process hot paths, plus end-to-end CLI timings):

```sh
blood bench
./bench.sh
```

## CLI

```sh
etch INPUT.json [-o OUT.pdf] [--logo IMAGE] [--color COLOR] [--size a4|letter] [--landscape] [--validate]
```

Exactly one positional `INPUT` is required; options may appear in any order.
Repeating `-o`, `--logo`, `--color`, or `--size` uses the last value.
`--landscape` is a flag and always sets landscape.

| Argument / option | Behavior |
|---|---|
| `INPUT.json` | Input document path. `-` reads the JSON document from stdin. |
| `-o OUT.pdf` | Output path, relative to the current directory. Default when omitted: input with trailing `.json` replaced by `.pdf` (or `.pdf` appended), e.g. `proposal.json` → `proposal.pdf`, `doc` → `doc.pdf`; stdin (`-`) defaults to stdout. `-o -` writes PDF bytes to stdout. |
| `--logo IMAGE` | Overrides `brand.logo`. Resolved relative to the current directory; the JSON logo is not read. |
| `--color COLOR` | Overrides `brand.color`; same named/hex syntax as JSON. |
| `--size a4\|letter` | Overrides `page.size`. Default is `a4`. |
| `--landscape` | Forces `page.landscape = true` (there is no option to force portrait when the JSON sets landscape). |
| `--validate` | Parses and validates the schema only. Does not open logo/image assets, render, or write a PDF. On success prints `INPUT: valid` (the literal input argument) to stdout and exits `0`. `-o` is ignored. |
| `-h`, `--help` | Prints usage to stdout and exits `0`. |

### Exit codes

| Code | Meaning |
|---|---|
| `0` | Success, `--help`, or `--validate` success. |
| `1` | Runtime or input error: unreadable input/logo/image, unwritable output, malformed JSON, schema error, bad image, or layout error. |
| `2` | CLI usage error: missing/extra positional argument, unknown option, missing option value, invalid `--color`, or invalid `--size`. |

### Output, warnings, and errors

- A successful render writes `N blocks -> OUT` to stderr (`N` is the number of blocks; `OUT` is the output path, or `stdout` when writing to stdout).
- Warnings also go to stderr. Stdout carries only PDF bytes when `-o -` or stdin defaults to stdout, and only the `--validate`/`--help` text otherwise.
- Characters the built-in fonts cannot display are replaced with `?` and reported after rendering as `warning: N characters are not in the built-in fonts and were printed as ?`.
- Error lines go to stderr prefixed with `etch: `:
  - Schema error: `etch: INPUT: /json/pointer: message` (e.g. `etch: proposal.json: /blocks/1/type: unknown block type "chart" (expected text, kpis, callout, keyvalue, table, or image)`)
  - Malformed JSON: `etch: INPUT: invalid JSON`
  - Unreadable input/asset: `etch: could not read PATH`
  - Unwritable output: `etch: could not write PATH`
  - Bad image: `etch: PATH: not an image Etch can read`
  - Too many columns: `etch: INPUT has too many columns to fit on a page; try --landscape or fewer columns`
  - Block too tall: `etch: INPUT: /blocks/INDEX: block is too tall to fit on a page`
- Output files are created with normal readable permissions.

### Asset paths

Paths inside JSON (`brand.logo` and image `src`) are resolved relative to the
directory containing the `INPUT.json` file. For stdin (`-`) they are relative to
the current working directory. Absolute paths are used as-is. Network URLs are
not supported.

The `--logo` override is resolved relative to the current working directory
(not the input directory).

### CLI examples

```sh
# Render the committed examples
etch examples/proposal.json -o proposal.pdf
etch examples/statement.json -o statement.pdf
etch examples/quote.json -o quote.pdf

# Validate without touching assets (prints "examples/proposal.json: valid")
etch examples/proposal.json --validate

# stdin input and stdout output
cat examples/quote.json | etch - -o quote.pdf
etch examples/proposal.json -o - > proposal.pdf

# Overrides (logo path is relative to the current directory)
etch examples/proposal.json --logo brand/logo.jpg --color "#1e3a8a" --size letter --landscape -o custom.pdf

# Default output naming writes examples/proposal.pdf
etch examples/proposal.json
```

## JSON document schema (v1)

All user-facing text and values must be JSON strings. Validation is strict:
unknown object keys anywhere are errors (except arbitrary keys inside a
`badges` column's value→color map, where keys are cell values). Validation
reports the first error deterministically with a JSON Pointer path (`~` escapes
as `~0`, `/` escapes as `~1`). Validation performs no file I/O: it does not
check that logo or image files exist.

Minimal document:

```json
{ "title": "Hello", "blocks": [] }
```

### Top-level fields

| Field | Type | Default | Rules |
|---|---|---|---|
| `title` | string | **required** | Non-empty. Shown in the first-page header, the running header on later pages, and the PDF `/Title` metadata (UTF-16). |
| `subtitle` | string | `""` | Optional; first-page header only. |
| `brand` | object | `{}` | Optional; keys `color`, `logo`. |
| `brand.color` | color string | `"#15110e"` | Named (`red`, `green`, `blue`, `amber`, `purple`, `teal`, `pink`, `gray`, `navy`) or hex (`#rgb` / `#rrggbb`, `#` optional). |
| `brand.logo` | string | `""` | Optional path to a PNG, JPEG, WebP, GIF, or BMP image; empty means no logo. |
| `page` | object | `{}` | Optional; keys `size`, `landscape`. |
| `page.size` | string | `"a4"` | `"a4"` (595×842pt) or `"letter"` (612×792pt). |
| `page.landscape` | boolean | `false` | Swaps page width and height. |
| `footer` | object | `{}` | Optional; keys `text`, `audit`, `page_numbers`. |
| `footer.text` | string | `""` | Left footer line on every page. |
| `footer.audit` | string | `""` | Smaller audit line below the footer text on every page. |
| `footer.page_numbers` | boolean | `true` | Right footer line `Page k of N`. |
| `blocks` | array | **required** | May be empty (renders one page with header and footer). Every item is an object with a `type` and that block's fields. |

### Blocks

Every block requires `type` and rejects unknown keys. Where allowed, `title`
is an optional string defaulting to `""`. Tone values are `neutral` (default),
`positive`, `negative`, and `warning`.

#### `text`

```json
{ "type": "text", "title": "Overview", "text": "Paragraph one.\n\nParagraph two." }
```

- `text`: required non-empty string. `\n` is a forced line break; a blank line
  (`\n\n`) is a paragraph gap. Text wraps to the content width and splits across
  pages between lines.

#### `kpis`

```json
{
  "type": "kpis",
  "title": "Monthly savings",
  "items": [
    { "label": "Current cost", "value": "$ 420.000" },
    { "label": "Savings", "value": "+$ 125.000", "tone": "positive" }
  ]
}
```

- `title`: optional.
- `items`: required array of **1 to 4** objects:
  - `label`: required non-empty string.
  - `value`: required non-empty string.
  - `tone`: optional `neutral` | `positive` | `negative` | `warning`, default `neutral`.
- One row of equal-width tinted cards (10pt gaps); atomic, moves to a new page
  if it does not fit, and fails with block-too-tall if taller than a fresh page.

#### `callout`

```json
{ "type": "callout", "title": "Recommended plan", "body": "Save $ 125.000 per month.", "tone": "positive" }
```

- `title`: optional.
- `body`: required non-empty string.
- `tone`: optional `neutral` | `positive` | `negative` | `warning`, default `neutral`.
- Tinted box with a 3pt tone bar; atomic like `kpis`.

#### `keyvalue`

```json
{
  "type": "keyvalue",
  "title": "Customer",
  "columns": 2,
  "items": [
    { "key": "Prepared for", "value": "Comercio Sur S.A." },
    { "key": "Date", "value": "March 2026" }
  ]
}
```

- `title`: optional.
- `columns`: optional integer `1`–`3`, default `2` (must be a JSON integer
  literal; floats, exponents, and out-of-range values are rejected).
- `items`: required non-empty array of objects:
  - `key`: required non-empty string.
  - `value`: required string (may be empty).
- Rows paginate between rows; a single row never splits across pages. A row too
  tall for a fresh page fails with block-too-tall.

#### `table`

```json
{
  "type": "table",
  "title": "Rate comparison",
  "columns": ["Concept", "Current", "Diff", "Status"],
  "rows": [
    ["Debit rate", "1.20%", "-0.40%", "Active"],
    ["Credit 1 payment", "3.15%", "-1.05%", "At risk"]
  ],
  "align": ["left", "right", "right", "left"],
  "signed": ["Diff"],
  "badges": { "Status": { "Active": "green", "At risk": "amber" } }
}
```

- `title`: optional.
- `columns`: required non-empty array of unique non-empty strings.
- `rows`: required array (may be empty) of arrays of strings; every row must
  have exactly `columns.len()` cells; cells may be empty.
- `align`: optional array with one entry per column, each `"left"` or `"right"`.
  Default is automatic: right-aligned when every non-empty body cell of the
  column is a figure (digits, signs, currency symbols, `%`, thousands
  separators, etc.), otherwise left-aligned. Header cells follow the column
  alignment.
- `signed`: optional array of column names (must exist in `columns`, no
  duplicates, cannot overlap a `badges` column). Positive figures render green,
  negative figures red, zero/non-figures normal ink.
- `badges`: optional object mapping a column name (must exist, cannot overlap
  `signed`) to an object mapping **non-empty** cell values to color strings
  (named or hex). Unlisted non-empty values receive auto palette colors in
  first-appearance order (after 64 auto values, fallback is gray). Badge
  columns are left-aligned and render as tinted pills with bold readable text;
  a pill wider than its column falls back to plain wrapped text.
- Layout: columns fit the content width by need; cells wrap; the header row
  repeats on every page/fragment; odd body rows are striped; rows taller than a
  page split across pages with per-cell resume. A table starts on the current
  page only if its header plus at least one body row fits (or just the header
  when `rows` is empty); otherwise it starts a new page. If a column is squeezed
  below roughly one em of text width, layout fails with too-many-columns.

#### `image`

```json
{ "type": "image", "src": "assets/chart.png", "caption": "Monthly cost, 2026" }
```

- `src`: required non-empty local path (PNG, JPEG, WebP, GIF, or BMP); no URLs.
  A missing, unreadable, or undecodable file is an error.
- `caption`: optional string default `""`.
- The image is scaled to fit inside the content width × 45% of a fresh page's
  content height, preserving aspect ratio, centered when narrower than the
  content width. A non-empty caption wraps at 8pt muted text, centered 6pt
  below the image. Images are downsampled to at most 300 DPI at their printed
  size; identical resolved `src` paths are embedded once. Atomic: moves to the
  next page if it does not fit and never exceeds a fresh page.

## Examples

- [`examples/proposal.json`](examples/proposal.json) — A4 portrait proposal with
  `text`, `kpis`, `callout`, `keyvalue`, a `table` with signed and badge columns,
  brand logo, and footer (1 page).
- [`examples/statement.json`](examples/statement.json) — A4 portrait commission
  statement with a 60-row paginated table, signed figures, badges, and repeated
  headers (3 pages).
- [`examples/quote.json`](examples/quote.json) — A4 landscape catalog quote with
  `kpis`, `table`, an embedded `chart.png` image block with caption, and a
  `callout` (2 pages).
- [`examples/stress.json`](examples/stress.json) — Asset-free layout stress
  document: long paragraphs, all four KPI tones, a wrapping callout, a
  3-column key-value grid, and a 36-row signed/badge table with wrapping
  cells (2 pages). Render it with `etch examples/stress.json`.

## Rendering and visual behavior

- **Page geometry:** A4 595×842pt default, Letter 612×792pt; landscape swaps
  dimensions. 36pt margins all around, 30pt footer zone, 14pt gap between
  blocks.
- **First-page header:** optional brand logo top-right in a 140×42pt box,
  20pt bold title wrapped around the logo, 10.5pt muted subtitle, and a 2pt
  accent rule. If the wrapped title/subtitle outgrow the page they truncate
  with `...` (the full title stays in the PDF `/Title` metadata). **Continuation pages:** slim 8pt bold running title truncated
  with `...` if needed and a 1pt accent rule; no logo/subtitle.
- **Footer:** left `footer.text` at 8pt muted with `footer.audit` at 7pt muted
  below it; right `Page k of N` at 8pt muted when `page_numbers` is true. Long
  lines truncate with `...`; line breaks in footer text flatten to spaces.
- **Blocks:** KPI cards and callouts share the tallest height in a row and move
  atomically to the next page; key-value and table rows paginate between rows
  (table rows taller than a page split with resume); text splits between lines
  keeping at least two lines together at every break (orphan/widow control).
- **Fonts and PDF:** PDF 1.4 with built-in Helvetica and Helvetica-Bold
  (WinAnsi encoding), Flate-compressed page streams and images, `/Producer(Etch)`,
  and UTF-16BE `/Title`. Unsupported characters print as `?` with a stderr
  warning. No custom font embedding.
- **Charts:** there is no native chart engine; generate charts as images and
  embed them with `image` blocks.

### Performance

Measured 2026-12-29 with the release binary on a 4 vCPU Linux dev machine
(shared load, so wall times vary). Reproduce with `./bench.sh` (median of 7
CLI runs) and `blood bench`:

| Case | Median wall time |
|---|---|
| One-page `examples/proposal.json` (logo) | ~47 ms |
| `examples/statement.json` (3 pages, logo) | ~54 ms |
| `examples/quote.json` (2 pages, logo + chart) | ~67 ms |
| `examples/stress.json` (2 pages, no assets) | ~23 ms |

Peak RSS is ~8 MB on the statement. In-process medians from `blood bench`:

| Benchmark | Median |
|---|---|
| `bench_parse_table_5000` (parse + validate 5,000 rows) | ~1.2 ms |
| `bench_plan_table_5000` (table planning only) | ~28 ms |
| `bench_flow_table_5000` (flow the 5,000-row document) | ~25 ms |
| `bench_flow_long_text` (flow 2,500 lines) | ~1.1 ms |
| `bench_wrap_unbroken_word` (wrap a 100,000-char word) | ~0.25 ms |

## Out of scope for v0.1

The v0.1 package provides the native CLI engine above. Not included in this
release: FFI/library exports and Go, Ruby, or TypeScript bindings; npm/WASM
wrappers; native vector charts; PDF/A or encryption; custom/embedded fonts;
remote URL assets; explicit page-break blocks; and table of contents.
`package.blood` declares only the `image` dependency and has no `ffi` field yet.

## License

[MIT](LICENSE)
