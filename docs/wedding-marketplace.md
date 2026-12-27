# Wedding packages and order confirmation

The Wedding marketplace uses records created by signed-in vendors. Clients request a published package for a wedding date. A request starts as pending and becomes confirmed when its assigned vendor accepts it. The Admin Panel lists vendor-confirmed orders.

## Workflow

Wedding Manager loads published Vendor packages at Step 3. A complete package jumps to Step 11 for the invitation, followed by **Payment & Receipts**. Removing a package keeps the individual planning route, with venue, decoration, catering and photography choices from the Sylhet directory. Package orders use the published price. Individual requests use the agreed total entered in the Admin Panel and assigned to a coordinating vendor. The payment step offers a 50% advance and full payment after Vendor confirmation. New Wedding Dashboards require Admin verification of at least the advance.

```mermaid
sequenceDiagram
    actor Vendor
    actor Client
    participant DB as Supabase
    actor Admin
    Vendor->>DB: Load Sylhet venue choices
    Vendor->>Vendor: Choose a recommended package and customize venue and price
    Vendor->>DB: Publish or edit own package
    Admin->>DB: Review vendor drafts and published packages
    Client->>DB: Browse directory contacts and published packages in Wedding Manager
    Client->>DB: Send a package request or request an individual quote from Payment & Receipts
    opt Individual services
        Admin->>DB: Enter the agreed total and coordinating vendor
    end
    Vendor->>DB: View incoming orders and confirm own request
    DB->>DB: Record confirmed status and timestamp
    Client->>DB: Refresh the Wedding Manager request
    DB-->>Client: Show confirmed order and payment options
    Admin->>DB: Refresh vendor-confirmed orders
    DB-->>Admin: Show the same confirmed order
    Client->>DB: Submit a 50% advance or full payment reference
    Admin->>DB: Verify the transfer
    DB-->>Client: Unlock the Wedding Dashboard
```

## Data model

```mermaid
erDiagram
    AUTH_USERS ||--|| WEDDING_ACCOUNT_ROLES : receives
    AUTH_USERS ||--o{ WEDDING_VENDOR_PACKAGES : publishes
    AUTH_USERS ||--o{ WEDDING_PACKAGE_ORDERS : requests
    AUTH_USERS ||--o{ WEDDING_PACKAGE_ORDERS : confirms
    WEDDING_VENDOR_PACKAGES ||--o{ WEDDING_PACKAGE_ORDERS : receives
    WEDDING_VENDOR_PACKAGES {
        uuid id PK
        uuid vendor_id FK
        text template_key
        text venue_name
        text venue_area
        text venue_phone
        numeric price
        boolean published
        int version
    }
    WEDDING_PACKAGE_ORDERS {
        uuid id PK
        uuid package_id FK
        uuid client_id FK
        uuid vendor_id FK
        text venue_name
        text venue_area
        text venue_phone
        numeric price
        date event_date
        text status
        timestamptz confirmed_at
    }
```

## Access and data integrity

- Vendors can save one listing per recommended template. The Vendor can edit the business name, venue, phone and price or change the publication status. The package title and inclusions stay fixed. Earlier requests keep the business name, package details, venue and BDT price captured at submission.
- Clients can see published packages from current vendors and read their own requests. The order function checks the package version before creating the request.
- Vendors see only requests assigned to them. Confirmation changes a pending order once. Retrying the same request or confirmation keeps a single order record.
- Admins can review vendor drafts, published packages and vendor-confirmed orders. Row Level Security enforces access, and the order function derives ownership from the signed-in account. [Supabase RLS](https://supabase.com/docs/guides/database/postgres/row-level-security)

Apply `supabase_wedding_account_roles_migration.sql` first and `supabase_wedding_marketplace_migration.sql` second. Apply `supabase_wedding_package_templates_migration.sql` for the template and venue fields, and `supabase_sylhet_wedding_vendor_directory.sql` for the directory. Apply `supabase_wedding_manager_catalog_migration.sql` after both to enable the Wedding Manager catalog and plan submission. See [Wedding order payments and vendor settlements](wedding-order-payments.md) for the next step after vendor confirmation.
