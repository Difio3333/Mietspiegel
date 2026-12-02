# Golden flats

Each entry in `flats_2025.json` is one flat that was entered into the **official** calculator (https://2025.mietspiegel-muenchen.de/berechnung.html). The results are copied from its result page to the cent. **Never** fill in `expected` from this engine's own output.

```json
{
  "name": "Altbau Schwabing, 80,3 m²",
  "recorded": "2026-12-03",
  "input": {
    "area": 80.3,
    "period": 0,
    "options": ["gut", "guter_altbau", "guter_boden", "terrasse_balkon", "offene_kueche"],
    "flags": ["kuechengrundausstattung"],
    "operating_costs": [],
    "deviations": { "waermedaemmung": 0.5 }
  },
  "expected": {
    "average_per_m2": 14.25,
    "range_low_per_m2": 11.44,
    "range_high_per_m2": 17.02,
    "average_monthly": 1144.28,
    "range_low_monthly": 918.63,
    "range_high_monthly": 1366.71
  }
}
```

- `period`: construction-period id (0 = bis 1918 … 10 = 2022–2023).
- `options`: option ids from `data/mietspiegel_2025.json`.
- `expected`: any key can be left out if the official calculator doesn't show it.

## Coverage to aim for (30+ flats)

- Every Wohnlage, both central and non-central (range widths differ)
- Every Haustyp, including the edge construction periods 1948/1949, 1977/1978, 1998/1999 and 2018/2019
- Areas with decimals (80,3), the scope edges (20 and 160) and category edges (e.g. 80,0 vs 80,01)
- Monthly values whose third decimal is exactly 5 (e.g. 14,25 €/m² × 80,3 m² = 1.144,275 €). These cases **decide the rounding mode.**
- An inclusive rent with per-flat items (cable TV ÷ area)
- Justified deviations, including a sum that exceeds the range
