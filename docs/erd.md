# Berka bronze ERD

The 8 bronze tables (`<catalog>.bronze.*`) and how they join. Bronze keeps every column as a raw STRING; the types below are the logical types the values carry. Cardinalities were checked against the raw CSVs in `data/raw/`.

```mermaid
erDiagram
    district ||--o{ account : "branch of"
    district ||--o{ client : "home of"
    client ||--|{ disposition : "has"
    account ||--|{ disposition : "has"
    disposition ||--o| card : "issued on"
    account ||--o| loan : "granted"
    account ||--o{ order : "sends"
    account ||--o{ trans : "records"

    district {
        int A1 PK "district id"
        string A2 "district name"
        string A3 "region"
        int A4 "inhabitants"
        int A5_A8 "municipalities by size band"
        int A9 "number of cities"
        decimal A10 "urban inhabitants ratio"
        int A11 "average salary"
        decimal A12_A13 "unemployment 1995 / 1996"
        int A14 "entrepreneurs per 1000"
        int A15_A16 "crimes 1995 / 1996"
    }
    account {
        int account_id PK
        int district_id FK
        string frequency "statement frequency"
        string date "YYMMDD opened"
    }
    client {
        int client_id PK
        string birth_number "YYMMDD, month +50 for women"
        int district_id FK
    }
    disposition {
        int disp_id PK
        int client_id FK
        int account_id FK
        string type "OWNER or DISPONENT"
    }
    card {
        int card_id PK
        int disp_id FK
        string type "junior, classic, gold"
        string issued "YYMMDD hh:mm:ss"
    }
    loan {
        int loan_id PK
        int account_id FK
        string date "YYMMDD"
        int amount
        int duration "months"
        decimal payments "monthly payment"
        string status "A, B, C, D"
    }
    order {
        int order_id PK
        int account_id FK
        string bank_to
        string account_to
        decimal amount
        string k_symbol "payment purpose"
    }
    trans {
        int trans_id PK
        int account_id FK
        string date "YYMMDD"
        string type "PRIJEM credit; VYDAJ, VYBER debit"
        string operation
        decimal amount
        decimal balance
        string k_symbol
        string bank "partner bank"
        string account "partner account"
    }
```

## Cardinality notes

| Relationship | Rule | Observed |
|---|---|---|
| account to disposition | 1 to many; each account has exactly 1 `OWNER` | 4,500 accounts, 5,369 dispositions |
| disposition to card | 0 or 1 card per disposition | all 892 cards sit on `OWNER` dispositions |
| account to loan | 0 or 1 loan per account | 682 loans, no account repeats |
| `order.account_to`, `trans.account` | partner account at another bank, not a foreign key | |
| `district.A12`, `district.A15` | numeric, but may hold `'?'` | `'?'` in 1 district; staging casts it to NULL |

`district.A5_A8`, `A12_A13` and `A15_A16` each stand for several raw columns, grouped to keep the diagram readable.
