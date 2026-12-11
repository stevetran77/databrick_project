# Retail Banking

The retail-banking domain of a Czech bank (Berka / PKDD'99 dataset, 1993–1998): who holds accounts, how money moves, and which loans go bad.

## Parties

**Client**:
A person known to the bank, linked to one or more **Accounts** through **Dispositions**.
_Avoid_: User, person

**Customer**:
A **Client** who is the **Owner** of at least one **Account**. A **Client** who is only a **Disponent** is not a **Customer**.
_Avoid_: Account holder, member

**Disposition**:
The link between one **Client** and one **Account**, carrying that **Client**'s role on it: **Owner** or **Disponent**.
_Avoid_: Relationship, access, mandate

**Owner**:
The **Disposition** role of the **Client** who holds an **Account** and is responsible for its **Loans**.
_Avoid_: Primary holder

**Disponent**:
The **Disposition** role of a **Client** authorised to operate an **Account** they do not own.
_Avoid_: User, secondary holder, co-owner

**District**:
The geographic region where a **Client** lives or an **Account**'s branch is located, with its demographic and economic profile.
_Avoid_: Region, area, branch

## Accounts and money movement

**Account**:
A bank account opened at a **District** branch, owned by exactly one **Owner**.
_Avoid_: Customer, wallet

**Statement Frequency**:
How often the bank issues statements for an **Account**: monthly, weekly, or after each **Transaction**.
_Avoid_: Fee frequency, issuance

**Transaction**:
One movement of money on an **Account**, either a **Credit** or a **Debit**.
_Avoid_: Trans, payment, operation

**Credit**:
A **Transaction** that adds money to an **Account**.
_Avoid_: Income, deposit, inflow

**Debit**:
A **Transaction** that takes money out of an **Account**, including cash withdrawals.
_Avoid_: Withdrawal, expense, outflow

**Permanent Order**:
A standing instruction to send a fixed amount from an **Account** to a recipient on a regular basis.
_Avoid_: Order, standing order, direct debit

**Card**:
A payment card (junior, classic or gold) issued on a **Disposition**.
_Avoid_: Credit card

## Lending

**Loan**:
Credit granted to an **Account**, repaid in monthly payments over a fixed duration.
_Avoid_: Credit, debt

**Loan Status**:
The state of a **Loan**: finished and paid (A), finished and unpaid (B), running and on track (C), or running and in debt (D).
_Avoid_: Loan state, grade

**Finished Loan**:
A **Loan** whose contract has ended (**Loan Status** A or B).
_Avoid_: Closed loan, completed loan

**Bad Loan**:
A **Loan** with **Loan Status** B or D.
_Avoid_: Default, NPL, delinquent loan

**Good Loan**:
A **Loan** with **Loan Status** A or C.
_Avoid_: Performing loan, healthy loan

**Default Rate**:
The share of **Finished Loans** that are **Bad Loans** (status B over A + B).
_Avoid_: Bad rate, delinquency rate
