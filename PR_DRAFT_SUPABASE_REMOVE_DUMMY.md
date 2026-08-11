PR draft: supabase/remove-dummy-data -> main

Summary
- Stop frontend mock seeding and wire core providers to repository implementations (fetch from Supabase)
- Add storage cleanup preview+delete script
- Wire Expense provider write flows to ExpenseRepository (backend RPCs)
- Add guidance to rotate service_role key after using admin scripts

Checklist
- [ ] Rotate service_role key in Supabase (DO THIS IMMEDIATELY after admin ops)
- [ ] Test storage cleanup script locally (requires npm install @supabase/supabase-js)
- [ ] Verify provider write flows (Expense, Sales, Purchase, Inventory, Customer, Supplier) are fully wired
- [ ] Manual check: Storage buckets for test/demo files
- [ ] Run app and smoke test flows (login, fetch data, record expense)

Notes
- Expense provider now calls backend repo methods and refreshes list after writes.
- Other providers still contain some local write paths and should be converted similarly. Can proceed incrementally.
- Do not commit service_role keys; use environment variables.
