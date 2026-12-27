# Supabase Setup Guide - VOWORA

This guide details the complete configuration required to connect **VOWORA** to your live Supabase project.

---

## Step 1: Create a Supabase Project
1. Go to [https://supabase.com](https://supabase.com) and log in or create an account.
2. Click **New Project**, enter a project name (e.g., `vowora-wedding-planner`), set a strong database password, and select your region.

---

## Step 2: Retrieve Supabase URL & Anon Key
1. In your Supabase Dashboard, navigate to **Project Settings** (gear icon) -> **API**.
2. Copy the **Project URL** and the **`anon` public key**.

---

## Step 3: Insert Credentials into Vowora Code
Open `lib/core/constants/vowora_constants.dart` and replace the placeholder values:

```dart
static const String supabaseUrl = 'https://your-project-id.supabase.co';
static const String supabaseAnonKey = 'your-anon-public-key-here';
```

---

## Step 4: Run SQL Migration & Enable Row Level Security (RLS)
1. Open your Supabase Dashboard -> **SQL Editor**.
2. For a fresh project, click **New Query** and paste `supabase_schema.sql`. For an existing project, apply the relevant incremental migration. The base schema contains data-clearing statements.
3. Click **Run**. This will automatically create:
   - `profiles`
   - `wedding_profiles`
   - `budget_items`
   - `guests`
   - `vendors`
   - `checklist_tasks`
   - `timeline_events`
   - Automated `on_auth_user_created` trigger for profile initialization.

### Wedding account roles

Run `supabase_wedding_account_roles_migration.sql` once in the SQL Editor. The migration preserves existing records and assigns the Client role to existing accounts that lack a Wedding role. It can be rerun without resetting assigned roles.

To appoint a Wedding administrator, create or locate the intended account under **Authentication → Users**. Copy its UUID. In **Table Editor → wedding_account_roles**, find that UUID in `user_id` and change `role` to `admin`. The assigned person signs in through the same Vowora Login screen. Promotion and revocation are picked up the next time the account enters Home. The Admin Panel's account-count request checks the current database role on every call.

See [Wedding role routing and report diagrams](docs/wedding-account-routing.md).

### Wedding packages and orders

After the Wedding role migration, run `supabase_wedding_marketplace_migration.sql` in SQL Editor. It creates the package catalog, order records, and the order request and confirmation functions. Existing Wedding bookings remain in their original tables.

Publish an offer under **Vendor Home → Packages**. A Client selects it in **Wedding Manager → Step 3** and sends the request from **Payment & Receipts**. Confirm it under **Vendor Home → Incoming Orders**. The Client can refresh the payment status in Wedding Manager, and the Admin Panel shows vendor-confirmed requests.

See [Wedding marketplace workflow and ER diagram](docs/wedding-marketplace.md).

### Sylhet Wedding vendor directory

Run `supabase_sylhet_wedding_vendor_directory.sql` in SQL Editor to populate venue, decoration, catering, and photography choices in Wedding Manager. The import can be rerun and keeps publicly published prices and planning estimates distinct. See the [Sylhet source verification report](docs/sylhet-wedding-vendor-report.md).

### Recommended Wedding packages

Run `supabase_wedding_package_templates_migration.sql` after the Wedding marketplace migration. Apply the Sylhet directory SQL above for the venue choices. The existing Vendor account can select **Garden Essentials**, **Signature Celebration** or **Grand Reception** on **Vendor Home → Packages**. Choose a venue to prefill its area and public phone, then review the business name and suggested total before saving a draft or publishing. Each Vendor account can save one listing per template. The Admin Panel shows saved packages and vendor-confirmed orders, with the booked venue preserved when a Vendor edits a package later.

### Real providers in Wedding Manager

Apply `supabase_wedding_manager_catalog_migration.sql` after the directory and package template migrations. **Wedding Manager → Create Wedding** uses the real Sylhet directory in its venue, decoration, catering and photography steps. Directory selections are private planning records. The Vendor’s recommended package editor uses the same 13 headings and prefilled inclusions.

Apply [the Wedding budget and photos migration](supabase_wedding_budget_and_photos_migration.sql) next. It adds sourced photo URLs, selectable vendor options with publicly listed prices, and budget tiers for published packages. Under **Venue Selection** or **Package Selection**, clients can set a budget limit and see how their choices affect the estimated total. The final save validates the same limit against the stored package and directory prices. Vendors can choose a budget tier, set an exact package price and mark included services on custom packages.

After configuring Wedding order payments, apply [the Wedding Dashboard payment migration](supabase_wedding_dashboard_payment_gate_migration.sql). Complete packages continue from Step 3 to Step 11 and then to **Payment & Receipts**. Clients can also remove a package and choose individual services. For individual plans, use **Admin Panel → Individual wedding quotes** to record the agreed total and assign a coordinating vendor. Clients can open the Wedding Dashboard once the request is saved. The Payments tab shows the current status and offers **50% Half Advance** or **100% Full Payment** once the Vendor confirms the request.

### Wedding payment verification and vendor payouts

After the marketplace migration, apply `supabase_wedding_payments_migration.sql` in SQL Editor. Configure the merchant payment instructions and commission rate with the SQL in [Wedding payment setup and report diagram](docs/wedding-order-payments.md). No merchant destination or commission is seeded.

Use a confirmed order to test **View payments** as the Client and Admin, then **View settlement** as the assigned Vendor. Client references are checked against the merchant statement before approval. Payout records are added after the transfer has completed outside Vowora.

### Wedding Admin and Vendor workspaces

Apply [the Wedding workspace migration](supabase_wedding_admin_workspace_migration.sql) after the Wedding payment and dashboard payment migrations. Create and confirm the Admin account under **Authentication → Users**. Supabase Auth handles the password. In SQL Editor, replace `admin@example.com` with the confirmed account's email and run:

```sql
insert into public.wedding_account_roles (user_id, role)
select id, 'admin' from auth.users
where lower(email) = 'admin@example.com' and email_confirmed_at is not null
on conflict (user_id) do update set role = excluded.role;

select user_id, email from public.wedding_admin_accounts;
```

The same app Login opens the Admin Panel for that account.

The Admin Panel shows live Wedding account counts, order and payment records, and package activity. Admins can approve a pending payment or decline it with a reason. Vendor Home shows the signed-in vendor's package and order activity.

### Birthday booking schema
The Birthday module uses separate tables and is not created by `supabase_schema.sql`.
In the SQL Editor, run `supabase_birthday_schema.sql` after the main schema. For an
existing installation, apply `supabase_birthday_payment_migration.sql` after the
Birthday schema to add partial-payment fields and transaction idempotency. These
scripts create the Birthday tables only when absent; they do not create duplicate
tables. If PostgREST still reports `PGRST205`, refresh the schema cache from the
Supabase Dashboard or run `NOTIFY pgrst, 'reload schema';` in the SQL Editor.

Payment table writes are restricted to trusted server-side code. Do not grant the
Flutter client direct payment or booking-status writes. A production checkout also
requires a deployed Edge Function or equivalent backend configured with a
Bangladesh-compatible gateway's merchant credentials and verified callback flow.

### Conference module schema
Run `supabase_conference_migration.sql` in the SQL Editor to add the Conference
tables and owner-scoped policies. The migration is additive and does not alter,
drop, or recreate existing booking tables. The deployed database is not available
from this repository, so inspect its actual booking-table definitions before
making any separate schema changes. The local codebase references a legacy
`conference_booking` table, while an earlier feature specification refers to
`conference_bookings`; this migration intentionally leaves both names untouched.

The migration creates an empty `conference_providers` catalog. Populate it with
approved provider records and category-specific `details` JSON before production
use; the existing Dart seed data is demo-only and is used only when Supabase is
not configured. Do not mark unverified seed listings as real providers. Authenticated
events and bookings are protected by owner-based RLS. Guest-created events and
selections remain on that device and are estimates, not provider-confirmed bookings.
Hall availability is enforced by a unique database index inside the booking RPC.
Invitation records are saved as drafts; SMS is not sent.

**Do not rerun `supabase_schema.sql` against a populated project without reviewing
it first.** That legacy setup script contains `TRUNCATE ... CASCADE` statements.

---

## Step 5: Enable Email / Password Authentication
1. Go to **Authentication** -> **Providers** -> **Email**.
2. Turn ON **Enable Email provider**.
3. (Optional) Disable "Confirm email" if you want instant registration without waiting for email verification during testing.

---

## Step 6: Configure Google OAuth
1. Go to the [Google Cloud Console](https://console.cloud.google.com/).
2. Create OAuth 2.0 Credentials (Client ID and Client Secret).
3. Set Authorized Redirect URI in Google Cloud to:
   `https://<YOUR-SUPABASE-PROJECT-ID>.supabase.co/auth/v1/callback`
4. In Supabase Dashboard -> **Authentication** -> **Providers** -> **Google**:
   - Toggle ON Google Provider.
   - Enter your **Client ID** and **Client Secret**.

---

## Step 7: Configure Apple OAuth
1. Create a Services ID and Private Key in your [Apple Developer Portal](https://developer.apple.com/).
2. Configure Return URL: `https://<YOUR-SUPABASE-PROJECT-ID>.supabase.co/auth/v1/callback`
3. In Supabase Dashboard -> **Authentication** -> **Providers** -> **Apple**:
   - Toggle ON Apple Provider and fill in Service ID, Team ID, Key ID, and Secret Key.

---

## Step 8: Configure Facebook OAuth
1. Go to [Meta for Developers](https://developers.facebook.com/).
2. Create an App -> Add Facebook Login product.
3. Add Valid OAuth Redirect URI: `https://<YOUR-SUPABASE-PROJECT-ID>.supabase.co/auth/v1/callback`
4. In Supabase Dashboard -> **Authentication** -> **Providers** -> **Facebook**:
   - Toggle ON Facebook Provider and fill in App ID and App Secret.

---

## Step 9: Configure Supabase Storage
1. Go to **Storage** in Supabase Dashboard.
2. Click **New Bucket**, name it `avatars`, and set it to **Public**.
3. Add RLS policy allowing authenticated users to upload images into `avatars`.

---

## Step 10: Run the Vowora Application
Run the app using:
```bash
flutter run
```
If OAuth credentials are not configured yet, VOWORA automatically provides user-friendly notification popups without crashing. Email/password authentication and offline guest mode work out of the box!
