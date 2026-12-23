# DunePoint Property Rental Database

A relational database for a fictional Dubai property rental agency. It covers owners, agents, properties, tenants, leases, rent payments and maintenance.

**My part:** responsible for the SQL and the report in a team of 4. Database Management Systems course, University of Dubai, Fall 2026.

![ERD](erd.png)

## What is inside

| File | What it does |
|---|---|
| `dunepoint.sql` | Creates the database, adds sample data, then runs the updates, views and 6 reports |
| `negative_tests.sql` | 14 statements that each break a business rule. The database must refuse all of them. |
| `erd.png` | Entity relationship diagram of the first design |

- **8 tables** and **21 business rules**, listed at the top of `dunepoint.sql` with the constraint or trigger that enforces each one
- **5 triggers:** tenants must be 18 or older, a property cannot have two active leases, a lease changes the property's status, every lease change is logged in `lease_audit`, and a terminated lease cannot take payments
- **3 views:** tenant leases, available properties and agent performance

## Design choices

- An owner, tenant or property with a lease cannot be deleted (`ON DELETE RESTRICT`), so contract history is never lost by accident.
- Payments are deleted with their lease (`CASCADE`), because they mean nothing without it.
- Money is stored as `DECIMAL(10,2)` to avoid rounding errors.

The script also shows a schema change on live data: it adds `is_furnished`, renames `occupation` to `job_title`, and renames `maintenance_requests` to `maintenance_tickets`. The diagram shows the names before that change.

## Run it

With XAMPP: open phpMyAdmin, choose **Import** and select `dunepoint.sql`.

Or from a terminal:

```bash
mysql -u root -p < dunepoint.sql
mysql -u root -p --force property_rental_db < negative_tests.sql
```

The second command should print 14 errors. That is the expected result.

**Note:** `dunepoint.sql` drops and recreates `property_rental_db`, so run it on a test server. All names, emails and numbers are invented.
