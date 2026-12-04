# Development demonstration seeds

`001_demo_workflows.json` is the Phase 2.3 development fixture. It contains only
fictional, namespaced records and is applied through the restricted runtime
account by `backend/scripts/seed-database.js`.

The fixture deliberately contains no journeys, journey events, sharing
consents, alerts, alert recipients or GPS coordinates. Its routes are inactive
drafts and are explicitly labelled as fictional demonstration data, not
verified live transport information. The stored password hashes have no shared
or published plaintext password and are not login credentials.

Run the seed only through `npm run seed` from `backend/`. The runner refuses any
environment other than `development`, verifies the complete migration ledger,
and inserts the fixture in one transaction. Existing matching records are left
unchanged. Any stable-key collision with different data stops and rolls back the
run; there is no update, reset, delete or production-seed mode.
