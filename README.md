# aiworkshop

AI Workshop - OpenEdge ABL sample project.

An OpenEdge 12.8 GUI project on the `sports2000` database, built around the business-entity pattern
(`src/business/`: `CustomerEntity`, `EntityFactory`, `CustomerDataset.i`) with two windows
(`src/CustomerWin.w`, `src/ItemWin.w`).

Content is taken from step 16 of ProjectGengar.

## Layout

- `src/` - ABL source (business entities and windows)
- `doc/` - documentation of the business-entity pattern
- `dump/` - summary of the `sports2000` schema
- `.windsurf/` - AI rules and workflows used in the workshop
- `openedge-project.json`, `build.xml` - project and PCT build configuration

## Getting started

1. Create the `sports2000` database in `db/` (`ant db`, requires `DLC` and PCT).
2. Open the folder in VS Code with the OpenEdge ABL extension.
