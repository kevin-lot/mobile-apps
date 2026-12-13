# Development of Podkast

The code generation, the checks and the dependencies are the same for all
the apps: [development.md](../development.md). Run the commands of this file in
`apps/podkast`.

## Changing the database schema

`drift_schemas/` keeps the schema of every version, `database.steps.dart` one
typed step per upgrade, and `test/drift/` tests every upgrade path.

1. Change the tables in `lib/src/db/database.dart` and increase
   `schemaVersion`.
2. Save the new version and regenerate the steps:

   ```bash
   dart run drift_dev make-migrations
   ```

3. Write the `fromNToM` step. Data to copy goes in a class in
   `lib/src/db/imports/` that writes with the versioned schema (`SchemaM`).
4. Add a data test in `test/drift/podkast/migration_test.dart`, then run
   `flutter test test/drift`.
