# Wedding order payments and vendor settlements

This workflow attaches payments and settlement records to orders from the Wedding marketplace. It starts when the assigned Vendor confirms an order. Amounts are in BDT.

```mermaid
sequenceDiagram
    actor Client
    actor Vendor
    actor Admin
    participant DB as Supabase
    Vendor->>DB: Confirm Wedding order
    Client->>DB: Read merchant instructions and amount due
    Client->>DB: Submit transfer reference after paying the merchant
    Admin->>DB: Verify against merchant statement or reject with reason
    DB->>DB: Update verified balance and calculate Vowora commission
    Vendor->>DB: View earnings, amount due and payout history
    Admin->>DB: Record completed vendor transfer and reference
    DB->>DB: Update outstanding vendor amount
```

## Supabase setup

Apply the role migration, then the marketplace migration, then `supabase_wedding_payments_migration.sql`. The payment migration adds private payment and payout tables and authenticated functions. It keeps previously recorded payments in their original tables.

Use an approved merchant account for Vowora. In SQL Editor, replace both `NULL` values below with the merchant's customer-facing instructions and the agreed commission rate in basis points. The required fields reject this example as written. One percentage point is 100 basis points. Use a distinct method key if the merchant account changes, and reconcile transfers sent to the earlier account before switching.

```sql
insert into wedding_marketplace_private.payment_settings
    (singleton, method, instructions, commission_bps)
values (
    true,
    'bank_transfer',
    NULL, -- approved recipient and transfer instructions
    NULL  -- agreed commission rate in basis points
)
on conflict (singleton) do update
set method = excluded.method,
    instructions = excluded.instructions,
    commission_bps = excluded.commission_bps;
```

The Client transfers funds using the displayed merchant instructions. Vowora stores the reference and expected amount for review. The Admin compares them with the merchant statement. The same workflow records a payout after an external transfer and stores its reference for reconciliation. Use a merchant and settlement arrangement that supports your business before collecting live funds. [Bangladesh Bank annual report on merchant acquiring and escrow](https://www.bb.org.bd/pub/annual/anreport/ar2024-2025.pdf#page=173)

## bKash demo checkout

Apply [the bKash demo setup](../supabase_wedding_bkash_demo.sql) and then [the demo payment methods migration](../supabase_wedding_demo_payment_methods.sql). Demo checkout supports Card, Net Banking and Mobile Banking with 10% commission. The Dashboard opens after the Client sends the order request. After the assigned Vendor confirms each test order, select a 50% advance on one and 100% payment on the other.

- **Card** accepts the displayed test card and generates a `DEMO-CARD-` reference. It sends the payment reference and amount to Supabase.
- **Mobile Banking** displays a copyable sample recipient number for each wallet. Enter a unique `DEMO-` transaction ID.
- **Net Banking** lets the Client select a bank and enter a unique `DEMO-` receipt ID.

Approve demo payments from **Admin Panel → Payments**. The Dashboard Payments tab shows pending, approved and outstanding amounts. The database blocks payouts on demo receipts and prevents a single order from mixing demo and live payments.

## Calculation and access

- The Client can submit a 50% advance on an unpaid order or pay the full outstanding balance. One reference per order can await verification at a time. A rejected reference can be corrected and resubmitted.
- The first verified payment sets the commission rate for the order. Later installments keep that rate. Commission is rounded on cumulative verified receipts so splitting the order does not change the final fee.
- Vendor payable equals verified receipts minus Vowora commission. Outstanding vendor due equals payable minus recorded payouts. A payout must fit within that outstanding amount.
- The Client sees their own payment history and balance. The assigned Vendor sees settlement totals and payouts. Only Admin can make verification decisions or record payouts. The database checks these rules and records the timestamps and acting Admin for reconciliation.
