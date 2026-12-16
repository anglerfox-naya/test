# Choosing the type, risk and priority

## Type
| Type | Use when | Example |
| --- | --- | --- |
| bug | Existing behaviour is broken or differs from what the product promises | Duplicate button does nothing on stores with 50+ templates |
| feature | New behaviour, or a change to how something works today | Merchants can duplicate a discount template |
| ops | Work that may not change product code: servers, config, App Store listing, a reply that needs an engineer, data fixes | Move popup.anglerfox.com to the PHP 8.5 server |
| content | Text, translation or landing-page copy only | Update the BFCM banner text in 4 languages |
| customization | A change for one client's store, theme or private app | Add a size chart to one client's product page |

A support ticket can become any of these. A user question that needs no change is answered on the ticket, not filed.

## Risk Tier
- **high**: touches payments, checkout, discount functions, app scopes, migrations on large tables, or extensions.
- **medium**: changes existing merchant-facing behaviour.
- **low**: everything else (copy, internal tooling, isolated new screens behind a flag).
When unsure, choose the higher tier.

## Suggested Priority
- **p0**: production broken for many merchants, or money or data at risk. Drop everything.
- **p1**: important, this week.
- **p2**: normal (the default).
- **p3**: nice to have.
Agents suggest; the PM agent or a person decides.

## Writing rules
- Business words in Summary, Requirements and Acceptance Criteria. Code names appear only under Dependencies / Affected Areas, phrased as areas.
- Each acceptance criterion has one observable outcome.
- Keep a Summary to at most 5 lines: what, who is affected, why now.
