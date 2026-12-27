# Vowora Wedding account access

Vowora uses one Flutter Sign Up and Login flow with Supabase Auth. Sign Up allows Client and Vendor accounts. An authorized project operator assigns the Wedding Admin role through the Supabase Dashboard. Client accounts open the existing planner. Vendor accounts open a business workspace. Admin accounts open a panel with live Client and Vendor totals. The [marketplace workflow](wedding-marketplace.md) describes package publishing and order confirmation.

## Figure 1. Registration and home routing

```mermaid
flowchart TD
    Signup["Public Sign Up: Client or Vendor"] --> Auth["Supabase Auth"]
    Auth --> Trigger["Account creation trigger"]
    Trigger --> Roles["Wedding account roles"]
    Operator["Authorized Supabase project operator"] --> Assign["Assign admin to the chosen account UUID"]
    Assign --> Roles
    Signup --> Confirm["Confirm email when enabled"]
    Confirm --> Login["Shared Login"]
    Login --> Session["Signed-in session"]
    Session --> MFA["Complete MFA when required"]
    MFA --> Gate["Flutter Home route reads own stored role"]
    Roles --> Gate
    Gate -->|client| Client["Client Home"]
    Gate -->|vendor| Vendor["Vendor Home"]
    Gate -->|admin| Admin["Admin Panel"]
    Admin --> Counts["Database checks admin role and returns account totals"]
    Gate -->|lookup fails| Retry["Show retry or sign out"]
```

## Figure 2. Account data

```mermaid
erDiagram
    AUTH_USERS ||--|| WEDDING_ACCOUNT_ROLES : "one Wedding role per account"
    AUTH_USERS ||--o| PROFILES : "existing profile"
    AUTH_USERS {
        uuid id PK
    }
    WEDDING_ACCOUNT_ROLES {
        uuid user_id PK, FK
        text role "client, vendor, or admin"
    }
    PROFILES {
        uuid id PK, FK
        text full_name
    }
```

## SQL inventory and deployment

| Existing file | Responsibility |
| --- | --- |
| `supabase_schema.sql` | Base profiles, Wedding data, payment records and profile-creation trigger. Its data-clearing statements make it unsuitable as an upgrade script. |
| `supabase_mfa_aal2_audit_migration.sql` | Existing MFA checks and policies for selected tables. |
| `supabase_wedding_account_roles_migration.sql` | Adds Wedding roles, an independent Auth insert trigger, a role backfill and the Admin account-count function. |

Apply the new migration in the Supabase SQL Editor before using the new build. Existing users get Client unless a role is already present in the new table. Review and assign existing Vendor and Admin accounts by UUID. The migration deliberately avoids importing earlier profile and Auth metadata roles because those fields may have been editable through older application configurations.

To assign an administrator through SQL Editor, replace the zero UUID below with the exact ID from **Authentication → Users**. Running the command displays the updated row for verification.

```sql
update public.wedding_account_roles
set role = 'admin'
where user_id = '00000000-0000-0000-0000-000000000000'::uuid
returning user_id, role;
```

Use the same command with `client` or `vendor` to revoke the Admin assignment. The app reads the role when entering Home. If a role was just changed while the app was open, sign out and back in to refresh the destination.

## Access rules

- The signup trigger treats the submitted role as a request for Client or Vendor during account creation. A submitted Admin value becomes Client. Later metadata edits have no effect on the stored role.
- Signed-in accounts can read only their own role. Public app sessions cannot insert, update or delete role rows.
- The Admin account-count function checks the caller's current database role before returning aggregate totals. It exposes no individual user details.
- The legacy Wedding booking and payment tables require their own authorization review before live admin payment and settlement features are connected.

[Supabase user management](https://supabase.com/docs/guides/auth/managing-user-data) · [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security)
