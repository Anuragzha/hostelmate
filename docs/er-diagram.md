# HostelMate Firestore Entity-Relationship Diagram

```mermaid
erDiagram
    organizations ||--o{ hostels : owns
    organizations ||--o{ memberships : has
    organizations ||--o{ hostel_invite_codes : issues
    organizations ||--o{ staff_invites : sends
    organizations ||--o{ fee_records : bills
    organizations ||--o{ community_posts : hosts
    organizations ||--o{ marketplace_listings : hosts
    organizations ||--o{ lost_found_items : hosts
    organizations ||--o{ audit_events : logs

    hostels ||--o{ hostel_blocks : contains
    hostels ||--o{ rooms : contains
    hostels ||--o{ attendance_records : tracks
    hostels ||--o{ leave_requests : receives
    hostels ||--o{ visitor_records : logs
    hostels ||--o{ repair_requests : tracks
    hostels ||--o{ meal_schedules : schedules
    hostels ||--o{ stock_items : stores
    hostels ||--o{ waste_logs : records
    hostels ||--o{ laundry_orders : processes
    hostels ||--o{ notices : publishes
    hostels ||--o{ emergency_contacts : configures
    hostels ||--o{ emergency_alerts : dispatches

    users ||--o{ memberships : holds
    users ||--o{ fcm_tokens : registers
    users ||--o{ notifications : receives
    users ||--o{ marketplace_bookmarks : bookmarks
    bootstrap_tokens }o--|| users : authorizes

    leave_requests ||--o| gate_passes : issues
    repair_requests ||--o{ history : audits
    meal_schedules ||--o{ meal_feedback : rates
    fee_records ||--o{ fee_receipts : receipts

    rooms ||--o{ shared_expenses : splits
    rooms ||--o{ expense_settlements : settles
```
