<p align="center">
  <img src="brand/logo.jpg" alt="Etch: a diagonal charcoal intaglio cut and diamond mark on warm archival paper" width="160" />
</p>

<h1 align="center">Etch</h1>

<p align="center">
  <strong>Turn structured JSON into branded, print-ready PDF documents, fast.</strong><br/>
  Written in <a href="https://blood-lang.org">Blood</a>
</p>

```sh
etch proposal.json -o proposal.pdf
etch statement.json --logo brand/mark.png --color "#1e3a8a" -o march-statement.pdf
etch quote.json --landscape -o catalog-quote.pdf
cat invoice.json | etch - -o invoice.pdf
```

Etch renders declarative JSON documents into crisp, multi-block PDFs—proposals, commission
statements, quotes, catalogs, and executive reports—in milliseconds, without headless Chrome,
HTML-to-PDF bridges, or multi-hundred-megabyte runtimes.

Where [Inkvein](https://github.com/husseymarcos/inkvein) turns a single CSV table into a PDF report,
**Etch** composes complete customer-facing documents from composable blocks:

- **Branded headers & footers:** logo, document metadata, accent palette, page numbers, and audit footers.
- **KPI stat cards & callouts:** side-by-side highlights, savings comparisons, and green/red signed deltas.
- **Tables & key-value grids:** wrapped text, right-aligned figures, colored status badges, repeated headers, and automatic page breaks.
- **Embedded visuals:** PNG, JPEG, and WebP logos, product thumbnails, and charts.
- **Single native binary + library/FFI:** built in Blood with multi-core page rendering and strict memory budgets—usable from the shell or embedded in Go, Ruby, and TypeScript apps.

## Planned CLI

```sh
etch INPUT.json [-o OUT.pdf] [options]
```

| Option | What it does |
|---|---|
| `-o OUT.pdf` | Output path (default: `INPUT.pdf`, or stdout when `-`) |
| `--logo IMAGE` | Override document logo (PNG, JPEG, WebP) |
| `--color COLOR` | Override primary accent color (hex or named color) |
| `--size SIZE` | Page size: `a4` (default) or `letter` |
| `--landscape` | Landscape orientation |
| `--validate` | Validate the input JSON schema without rendering |

## Document model (draft)

```json
{
  "title": "Savings Proposal",
  "subtitle": "Prepared for Comercio Sur · March 2026",
  "brand": { "color": "#15110e", "logo": "brand/logo.png" },
  "blocks": [
    {
      "type": "kpis",
      "items": [
        { "label": "Current monthly cost", "value": "$ 420.000" },
        { "label": "Proposed cost", "value": "$ 295.000" },
        { "label": "Monthly savings", "value": "+$ 125.000", "tone": "positive" }
      ]
    },
    {
      "type": "table",
      "columns": ["Concept", "Current", "Proposed", "Diff"],
      "rows": [
        ["Debit rate", "1.20%", "0.80%", "-0.40%"],
        ["Credit 1 payment", "3.15%", "2.10%", "-1.05%"]
      ]
    }
  ]
}
```

## Status

Early design & scaffolding. Implementation in [Blood](https://blood-lang.org) is starting next.

## License

[MIT](LICENSE)
