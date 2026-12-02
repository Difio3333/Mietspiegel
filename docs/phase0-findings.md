# Phase 0 findings: §3 open questions (researched 2026-12-01)

Status of each item in sd.txt §3, plus the full calculation model extracted from the official brochure.

## Summary

| §3 item | Status | Result |
|---|---|---|
| Wohnlagenkarte as open data | ❌ Not available | No dataset on opendata.muenchen.de (searches for "wohnlage" and "mietspiegel" return nothing). The map exists only as a geoportal viewer. |
| Calculator API for address → Wohnlage | ⚠️ Exists, not cleared | The calculator calls `GET /api/backend-service/adresssuche?searchString=…`. It is an internal backend with no published terms. **Not tested and not to be used without the city's permission.** |
| Rights to reuse | ❌ Reserved | Brochure and Impressum: *"Vervielfältigungen jeder Art, sowie Verkauf und alle sonstigen Rechte am Mietspiegel, der Dokumentation zum Mietspiegel und der Veröffentlichung im Internet bleiben der Landeshauptstadt München vorbehalten."* You need permission before publishing. |
| Map the official calculator | ✅ Done (see below) | Steps, inputs, tables and validation rules are documented. The tables are transcribed to `data/mietspiegel_2025.json`. |
| Legal framing (RDG) | ➖ Unchanged | Stay informational, as planned. |

**Consequence for the plan:** the engine and UI can be built now against the local data file. **Publishing** (store release) is blocked until the city answers the rights question. Plan for manual Wohnlage selection plus a link to the official map, because the address lookup can't be used without permission.

## Key architecture fact

The official calculator is a Vue single-page app. **The calculation runs on the server** (`POST /api/backend-service/berechnung`), so the exact rounding logic is not visible client-side. The 30 golden test flats from §2 are therefore the only way to confirm "to the cent". The open questions are where to round (per step or only at the end) and whether €/month is computed from the rounded €/m².

## Calculation model (Mietspiegel 2025, brochure version 01/2024)

```
average €/m²  = operating costs (Table 1, only for inclusive rents; 0 for net rent)
              + base price (Table 2: area × construction period)
              + Σ surcharges − Σ deductions (Table 3)
range         = average − down  …  average + up   (Table 4, depends on central/non-central Wohnlage)
with deviations = average + Σ justified deviations (Table 5), clamped to the range
```

- **Scope:** 20–160 m² of living space, privately financed flats. The calculator rejects anything else: *"Der Mietspiegel ist nur für Wohnungen mit einer Wohnfläche zwischen 20 und 160 m² anwendbar."*
- **Area lookup:** round up to the next category. The brochure's example: 80.3 m² → row 81–82.
- **Construction periods:** 11 classes, from "bis 1918" to "2022-2023". **There is no class for buildings from 2024 or later.** Decide how the app handles them, for example by rejecting them with an explanation.
- **Range (Table 4):** non-central −2.81 / +2.77. Central (the three "zentrale" Wohnlagen) −3.71 / +3.80.

### Calculator steps (routes in the official app, in order)

`wohnflaeche → baujahr → wohnlage → gebaeudetyp → haustyp → heizung → fussbodenheizung → sanitaerbereich → kueche → kuechengrundausstattung → elektrogeraete → fussboden → modernisierterBoden → terrasseBalkon → (ausstattung) → modernisierteFenster → abweichungen → betriebskosten → berechnungsergebnisse`

The calculator's state object has these fields: `wohnflaeche, selectedBaujahr, selectedWohnlage, selectedGebaeudetyp, selectedHaustyp, selectedUnvollstaendigBeheizung, selectedFussbodenheizung, selectedSanitaerbereich[], selectedKueche, selectedKuechengrundausstattung, selectedElektrogeraete[], selectedFussboden, selectedModernisierterBoden, selectedTerrasseBalkon, selectedBesondereAusstattung, selectedModernisierteFenster, abweichungen{wasser, rueckgebaeude, waermedaemmung, fassadeA, fassadeB, zusatz}`.

### Eligibility rules (from the brochure definitions and the calculator's error messages)

| Feature | Only allowed if building was built … |
|---|---|
| Sehr einfacher / Einfacher / Guter Altbau | before 1949 |
| Einfacher Nachkriegsbau | 1949–1977 |
| Anderer Haustyp | after 1948 |
| Hochhaus | 1949–1998 |
| Fußbodenheizung, Modernisiertes Bad, Terrasse/Balkon | before 1999 |
| Modernisierter Boden | before 2019 |
| Modernisierte Fenster | before 1949 |
| Kitchen appliance surcharges | only if the landlord provides a sink and fitted cupboards (Küchengrundausstattung) |
| Table 5: Rückgebäude | after 1948 |
| Table 5: Wärmedämmung | 1949–1998 |
| Table 5: Fassade a/b | before 1949 |

The calculator bundle also contains error strings for "Fenster mit Isolierverglasung", "Balkon > 10 m²" and "Ausrichtung des Balkons". These look like leftovers from earlier Mietspiegel versions and are not in the 2025 tables. Confirm this during the click-through.

### Altbau classification (brochure p. 19)

Altbau (built before 1949) is classified by two questions. This maps naturally to a two-question screen, a good candidate for reference images.

| | No style element | ≥1 of: stucco, largest room > 20 m², ceiling > 2.90 m |
|---|---|---|
| Attic not / partly converted | Sehr einfacher Altbau (−2.58) | Einfacher Altbau (−1.21) |
| Attic fully converted or no attic | Einfacher Altbau (−1.21) | Guter Altbau (+0.36) |

### Reference-image slots suggested by the criteria

The data suggests the image categories in sd.txt §4 should be:
- `wohnlage/`: map colour legend
- `gebaeudetyp/`: Hochhaus, Wohnblock
- `altbau/`: stucco, attic states
- `heizung/`: floor heating
- `bad/`: towel radiator, floor-level shower
- `kueche/`: open kitchen vs. cooking niche, Ceran/induction hob
- `fussboden/`: carpet/PVC vs. parquet/laminate/tiles
- `fenster/`
- `ausstattung/`: electric shutters, video intercom
- `fassade/`: Stilfassade

The earlier "elevator" guess has no surcharge in 2025.

## Sources

- Brochure PDF: https://2025.mietspiegel-muenchen.de/broschueren/Mietspiegel_2025_Broschuere.pdf (Tables 1–7, pp. 8–24; Wohnlagenkarte from p. 29)
- Official calculator: https://2025.mietspiegel-muenchen.de/berechnung.html. The routes, state fields and validation strings come from its public JS bundle.
- Wohnlagenkarte viewer: https://geoportal-karten-2025.muenchen.de/mietspiegel_wohnlage/
- Open-data addresses (dl-de/by-2-0, weekly): https://opendata.muenchen.de/dataset/adressen_opendata. These are usable for address autocomplete, but they carry no Wohnlage.
- Wohnungsbeschreibungsbogen 2025 (a useful checklist for the golden-test flats): https://stadt.muenchen.de/dam/Home/Stadtverwaltung/Sozialreferat/wohnungsamt/Mietspiegel/Mietspiegel-2025/MSP_Wohnungsbeschreibungsbogen_2025.pdf
- "Statistik, Dokumentation und Analysen" report: linked as "Dokumentation" on the calculator site. Not read yet, because the muenchen-transparent.de mirror has a broken TLS certificate.

## Next steps (for you)

1. **Write to the city.** Ask about (a) reusing the tables and texts in a free or commercial app, (b) access to the Wohnlage data or the address-search endpoint. Contact: Amt für Wohnen und Migration, Mietberatung. Hotline 089 233-40057, contact form at https://service.muenchen.de/intelliform/forms/01/03/03/kontaktformular_sozialreferat/index. GeodatenService München (Kommunalreferat) is a co-creator of the map and also worth contacting.
2. **Click through the official calculator once** in a browser, to confirm the step order and help texts, and to check the result's rounding.
3. **Collect 30 test flats** in the official calculator: inputs plus results to the cent. These become the golden tests.
