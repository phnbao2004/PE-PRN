# Personal Expense Tracker

Student Name: [YOUR NAME]  
Student ID: [YOUR STUDENT ID]  
Class: [YOUR CLASS]  
Flutter Version: 3.41.9 (Dart 3.11.5)  
GitHub Repository: [REPOSITORY URL]

## 1. Project Overview

Personal Expense Tracker is a Material 3 Flutter application backed by Supabase. Authenticated users can organize categories, record expenses and private receipt images, set a monthly budget, and review real monthly spending reports. Provider keeps UI state separate from Supabase access through the `UI → Provider → Service → Supabase` flow.

## 2. Features

- Email/password sign up, sign in, persistent session monitoring, and sign out.
- Per-user category CRUD with duplicate-name protection.
- Per-user expense CRUD, monthly/category filters, notes, and receipt images.
- Private receipt bucket, user-scoped paths, and temporary signed URLs.
- Monthly budget upsert, spending/remaining totals, progress, and exceeded warning.
- Monthly pie chart and category breakdown calculated from Supabase expenses.
- Loading, empty, validation, error, refresh, confirmation, and success states.
- Responsive phone/desktop navigation using Material 3.

## 3. Technologies

- Flutter 3.41.9 stable / Dart 3.11.5
- Supabase Auth, PostgreSQL, Storage, and Row Level Security
- `supabase_flutter`, `provider`, `image_picker`, `fl_chart`
- `intl`, `cached_network_image`, and `uuid`

## 4. Project Structure

```text
lib/
├── config/       # environment and application constants
├── models/       # category, expense, budget, and report models
├── services/     # all Supabase Auth/Database/Storage access
├── providers/    # authentication and feature state
├── screens/      # auth, home, categories, expenses, budget, reports
├── widgets/      # shared loading, empty, card, summary, dialog widgets
├── utils/        # validation, date/currency formatting, friendly errors
├── app.dart
└── main.dart
supabase/schema.sql
```

## 5. Supabase Setup

1. Create a project at the Supabase Dashboard.
2. In **Authentication → Providers**, keep Email enabled. Choose whether sign-ups require email confirmation.
3. Open **SQL Editor → New query**.
4. Paste and run all of [`supabase/schema.sql`](supabase/schema.sql).
5. Review the created tables and policies in **Database**.
6. Never expose or use the service-role key in this client application.

## 6. Database Setup

The SQL file creates:

- `categories`: many categories owned by one `auth.users` row.
- `expenses`: many expenses owned by one user; an optional category uses `ON DELETE SET NULL`.
- `monthly_budgets`: many budgets per user with exactly one row per `(user_id, month)`.
- checks for non-empty names/titles and valid monetary amounts.
- indexes for owner, date, and category queries.
- `updated_at` triggers and a category-ownership validation trigger.
- SELECT/INSERT/UPDATE/DELETE RLS policies using `auth.uid() = user_id`.

Run the schema with the Supabase project owner. It is idempotent for normal re-runs.

## 7. Storage Setup

The SQL creates or secures the private `receipts` bucket and adds four Storage RLS policies. Objects are stored as:

```text
{userId}/{expenseId}/{timestamp}.jpg
```

Confirm in **Storage → receipts** that **Public bucket** is disabled. Confirm the SELECT, INSERT, UPDATE, and DELETE policies all compare the first folder to `auth.uid()`. The app uses one-hour signed URLs and can refresh them when they expire.

## 8. Environment Configuration

No Supabase credential is committed. Both values are compile-time defines:

```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```

Use the **Project URL** and **anon/public key** from **Project Settings → API**. The anon key is intended for clients and is restricted by RLS; do not use a secret/service-role key.

## 9. How to Run

```bash
flutter pub get
flutter run --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

For PowerShell, the same command can be entered on one line. To validate the code:

```bash
dart format .
flutter analyze
flutter test
```

## 10. Screenshots

Add genuine screenshots after connecting your own Supabase project:

- [SIGN IN SCREENSHOT]
- [HOME SCREENSHOT]
- [CATEGORY CRUD SCREENSHOT]
- [EXPENSE AND RECEIPT SCREENSHOT]
- [BUDGET SCREENSHOT]
- [REPORT CHART SCREENSHOT]

Do not replace these with fabricated images. See [`REPORT_GUIDE.md`](REPORT_GUIDE.md) for the complete submission checklist.

## 11. Known Limitations and Solutions

- The app cannot provision a remote Supabase project itself; the project owner must run the supplied SQL once.
- Receipt thumbnails use signed URLs that expire after one hour. Reloading a list or using **Refresh receipt link** obtains a new URL.
- `image_picker` gallery output is compressed before upload. A failed database write triggers best-effort deletion of the newly uploaded file.
- Currency is consistently displayed as USD. Change `CurrencyFormatter` if the assignment requires another currency.
