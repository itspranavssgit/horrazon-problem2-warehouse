# Entity relationship diagram

```mermaid
erDiagram
 PLATFORM ||--o{ CAMPAIGN : hosts
 CAMPAIGN ||--o{ DAILY_AD_SPEND : records
 CUSTOMER ||--o{ LEAD : submits
 CAMPAIGN o|--o{ LEAD : acquires
 CUSTOMER ||--o{ ORDERS : places
 ORDERS ||--|{ ORDER_ITEM : contains
 PRODUCT ||--o{ ORDER_ITEM : sold_as
 CATEGORY ||--o{ PRODUCT : groups
 CATEGORY o|--o{ CATEGORY : parent_of
 PLATFORM { smallint platform_id PK; text name UK }
 CAMPAIGN { bigint campaign_id PK; smallint platform_id FK; text name }
 DAILY_AD_SPEND { bigint campaign_id PK,FK; date spend_date PK; numeric spend }
 CUSTOMER { bigint customer_id PK; text phone UK; text email }
 LEAD { bigint lead_pk PK; text lead_id; bigint source_legacy_id UK; bigint customer_id FK; bigint campaign_id FK; timestamptz created_at }
 ORDERS { text order_id PK; bigint customer_id FK; timestamptz ordered_at; text status }
 ORDER_ITEM { text order_id PK,FK; smallint line_no PK; text sku FK; numeric unit_price; numeric gst_rate }
 PRODUCT { text sku PK; bigint category_id FK; text name }
 CATEGORY { bigint category_id PK; bigint parent_id FK; text name }
```

Platform-scoped campaign names are unique. Daily spend has one key per campaign and date. The category self-reference supports arbitrary-depth trees.
