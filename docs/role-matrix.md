# HostelMate Role & Access Control Matrix

Every boundary below is enforced both in GoRouter navigation guards AND server-side via Cloud Firestore Security Rules (`isActiveAccount`, `isActiveMember`, `isActiveHostelMember`, `isSuperAdmin`, `isHostelStaff`, `isOrgStaff`) and Firebase Auth Custom Claims / `users/{uid}` suspension checks.

| Capability / Module | Student | Warden | Maintenance | Mess Manager | Super Admin |
|---|---|---|---|---|---|
| Join via Hostel Code (starts Pending) | Yes | No | No | No | No |
| Organization & Hostel Creation | No | No | No | No | Yes (post-bootstrap) |
| Approve Memberships / Assign Beds | No | Hostel-scoped | No | No | Org-wide |
| Invite Staff / Update Roles / Audit Log | No | No | No | No | Yes |
| Digital ID & Runtime Barcode | Own | No | No | No | No |
| Apply Leave & View Own Gate Pass QR | Own | Read Hostel | No | No | Read Org |
| Approve / Decline Leave & Scan Gate Pass | No | Hostel-scoped | No | No | Yes |
| Submit Repair & Rate / Reopen | Own room | Read Hostel | No | No | Read Org |
| Assign Repair to Maintenance | No | Hostel-scoped | No | No | Yes |
| Start / Resolve Repair (Before/After Photos) | No | No | Assigned jobs | No | No |
| Book Meals / Submit Meal Feedback | Own hostel | Read Hostel | No | Read Hostel | Read Org |
| Publish Menus / Stock / Waste / ML Forecast | No | No | No | Hostel-scoped | Yes |
| Laundry Orders & Visitor Requests | Own | Hostel-scoped | No | No | Read Org |
| Fee Ledger & Receipt Downloads | Own (read) | No | No | No | Transactional issue |
| Publish Notices / Acknowledge Alerts | No | Hostel-scoped | No | No | Yes |
| Community / Marketplace / Lost & Found | Org-scoped | Moderate Org | No | No | Moderate Org |
| Shared Room Expenses & Settlements | Roommates | No | No | No | No |
| Hold-to-Alert Emergency Dispatch | Own hostel | Acknowledge | No | No | Acknowledge |
| 3-Layer Push & Real-Time Inbox Alerts | Own | Own | Own | Own | Own |
