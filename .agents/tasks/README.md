# PRDs

Ralph reads PRD JSON files from this directory. Generated `prd-*.json` files are gitignored because they contain live loop state.

## Create a PRD

```bash
ralph prd "A short description of the Aura capability"
```

Or copy `TEMPLATE.json` to `prd-<slug>.json` and edit it.

## Run one iteration

```bash
ralph build 1
```

Use `ralph build 1 --no-commit` for a dry run. Keep stories small enough to finish in a single iteration.
