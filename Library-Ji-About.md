![Library Ji logo](Library-Ji-logo.png)

# Library Ji

**Library Management System**

Manages the catalogue, members, lending, returns, fines and reservations of a library.

Library Ji runs on **Android phones** and **Windows PCs**, keeps working **without internet**, and shares your organisation's data safely between everyone who uses it.

---

## Who is it for?

Everyone in your organisation gets a role, and sees only what that role needs.

| Role | What they can do |
|---|---|
| **Organisation Admin** | Everything: catalogue, members, lending, fines, acquisitions, users and reports. |
| **Librarian** | Catalogue, members, issue and return, fines, acquisitions, stock verification and reports. |
| **Library Assistant** | Issues and returns books, collects fines, handles reservations. |
| **Member** | Searches the catalogue, reserves books, sees own loans, fines and reservations. |

---

## What you can manage

Library Ji has 6 main areas:

- **Catalogue**
- **Members**
- **Issue and return**
- **Fines and fees**
- **Reservations**
- **Acquisitions**

### Catalogue

**You record:** Title, Author, ISBN, Accession number, Category, Publisher, Language, Copies, Price (charged if lost), Shelf location, Stock last verified, Status.
- **Status:** Active / Withdrawn
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** loans, reservations, on the same screen.
- **One-tap action:** “Stock verified today”. Available to: Organisation Admin, Librarian.

### Members

**You record:** Member number, Name, Type, Mobile (member logs in with this), E-mail, Address, Valid till, Status.
- **Type:** Student / Staff / Public
- **Status:** Active / Suspended / Left
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** loans, fines, reservations, on the same screen.

### Issue and return

**You record:** Book, Member, Issue date, Due date, Return date, Renewals, Overdue fine, Status.
- **Status:** Issued / Returned / Lost
- **Linked to:** book, member, so you pick them from a list instead of retyping.
- **Numbered automatically:** LIB-yyyy-nnn.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap actions:** “Return”, “Renew”. Available to: Organisation Admin, Librarian, Library Assistant.
- **One-tap action:** “Mark lost”. Available to: Organisation Admin, Librarian.

### Fines and fees

**You record:** Member, Loan, Type, Amount, Status, Paid on, Payment mode, Notes.
- **Type:** Overdue fine / Damaged book / Lost book / Membership fee / Other
- **Status:** Due / Paid / Waived
- **Payment mode:** Cash / UPI / Card / Other
- **Linked to:** member, loan, so you pick them from a list instead of retyping.
- **Numbered automatically:** RCT-yyyy-nnn.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap action:** “Collect”. Available to: Organisation Admin, Librarian, Library Assistant.
- **One-tap action:** “Waive”. Available to: Organisation Admin, Librarian.

### Reservations

**You record:** Book, Member, Requested on, Queue position, Status.
- **Status:** Waiting / Ready / Fulfilled / Cancelled
- **Linked to:** book, member, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap actions:** “Mark ready”, “Fulfilled”. Available to: Organisation Admin, Librarian, Library Assistant.
- **One-tap action:** “Cancel”.

### Acquisitions

**You record:** Title, Author, ISBN, Copies, Supplier, Estimated cost, Status, Received on, Notes.
- **Status:** Requested / Approved / Ordered / Received / Rejected
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap actions:** “Approve”, “Reject”, “Received”. Available to: Organisation Admin, Librarian.

### Highlights

Beyond simple record keeping, Library Ji includes:

- Catalogue with copies available.
- Members with validity.
- Issue / return / renew / lost with limits (14 days, 2 renewals, 5 books, fixed in code).
- Automatic overdue fine (2 per day) and receipts.
- Reservations with a queue.
- Purchase requests that add copies when received.
- Stock verification.

---

## Alerts that tell you what needs attention

Rows are colour-coded, and an alerts screen lists everything that needs attention. It is worked out on your own device, so it works offline too.

- 🔴 **Light red**: Overdue / membership expired. Due date or validity has passed.
- 🟠 **Orange**: Due soon. Due within the alert period.
- 🟢 **Green**: On loan / valid. Within due date.

---

## Dashboard, search and reports

- **Dashboard:** the figures that matter at a glance, items that need attention, and shortcuts to every area.
- **Search:** one search box across everything you are allowed to see.
- **8 ready-made reports:**

  - Books issued
  - Overdue books
  - Fines collected
  - Fines unpaid
  - Popular titles
  - Members list
  - Stock verification
  - Reservations

  Choose a report and a period, view it on screen, or download it as **Excel, PDF or CSV**.

---

## Who can see and change what

*Edit* means the role can add and change records; *View* means read-only.

| Module | Organisation Admin | Librarian | Library Assistant | Member |
|---|---|---|---|---|
| Catalogue | Edit | Edit | View | View |
| Members | Edit | Edit | View | View |
| Issue and return | Edit | Edit | Edit | View |
| Fines and fees | Edit | Edit | Edit | View |
| Reservations | Edit | Edit | Edit | Edit |
| Acquisitions | Edit | Edit | View | – |

People can be assigned to specific branches, and then see only the records of the branches they belong to. This is checked on the device **and again** in the organisation's shared sheet, so hiding a screen is never the only protection.

---

## Works without internet

Every phone and PC keeps its own copy of your data. You can add and change records anywhere, with or without a connection. When the internet is available, the app shares changes with your organisation's **own Google Sheet**, which holds the shared copy. There is no other server and no subscription server to depend on.

If two people change the same record at the same time, the app shows both versions **side by side** and lets you choose which to keep. Nothing is overwritten silently.

---

## Signing in (no passwords to remember)

1. **The administrator sets up the organisation once.** Choose *I am the admin*, enter your mobile number, name and organisation name, and connect the organisation's own Google Sheet by pasting a small script (an in-app guide walks you through it, with a *Copy script* button). The organisation is created and an **invite code** is shown.
2. **Each team member asks for access.** Choose *I am a user*, enter your mobile number, name and the invite code, and tap *Request access*.
3. **The administrator approves** the request under *Users & roles* and gives the person one or more roles.
4. From then on the app **opens straight in**. Each approved device keeps its own secret key; the shared sheet stores only a fingerprint of it.

The administrator can approve or reject requests, change roles, disable a person who has left, sign everyone out of every device, and recover the organisation on a new phone or PC with the admin key.

---

## Backup, history and your data

- **Password-protected backups:** create an encrypted backup of everything on your device, store it wherever you like, and check that it can be restored.
- **Change history:** an audit log records who changed what, and when.
- **Your own logo and organisation name:** the administrator can set them in the app.
- **Your data is yours:** it lives on your devices and in your own Google Sheet.

---

## Where things stand today

The **Android app** and the **Windows app** are both built (27 Nov 2026) and have passed our automated checks of the screens, forms, reports and business rules, and of the permission rules in the shared sheet.

**What this means for you**

- The Android app is a ready-to-install file and the Windows app is a ready-to-run folder. Neither is in the Google Play Store or the Microsoft Store yet.
- We have not yet tried them on real devices in the field. If you would like to pilot it with your team, contact us.

**Not included yet**

- Push reminders
- Barcode scan
- Configurable limits

---

## Frequently asked questions

**Do we need internet to use Library Ji?**  
No. Everything works offline. Internet is only needed to share changes between devices.

**Where is our data stored?**  
On each device, and in a Google Sheet that belongs to your organisation. We do not keep your data on our servers.

**Can several people use it at once?**  
Yes. Each person is approved by the administrator and given a role. Changes are shared when devices connect.

**What if someone leaves the organisation?**  
The administrator disables the account, and can sign that person out of every device.

**We have more than one branch. Can each see its own records?**  
Yes. Assign people to a branch and they see only that branch's records.

**Can I take my data out?**  
Yes. Every report can be downloaded as Excel, PDF or CSV, and encrypted backups can be created at any time.

**Is there an iPhone version?**  
Not yet. Today there are Android and Windows apps.
