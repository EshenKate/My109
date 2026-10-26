# Architecture Documentation

## 1. Architecture Choice

### Architecture Type: Monolithic

The CSU Lost & Found System uses a Monolithic Architecture.

This architecture fits the system because:

- The application is small and focused on a single purpose.
- Frontend and backend functionality are closely related.
- Development and deployment are simpler for a student project.
- Supabase already provides authentication, database, and API services in one platform.

---

## 2. System Architecture Diagram

```text
+---------------------+
|   Users (Students)  |
+----------+----------+
           |
           v
+---------------------+
| React + Vite Web App|
+----------+----------+
           |
           v
+---------------------+
|      Supabase       |
| Authentication API |
| Database API       |
+----------+----------+
           |
           v
+---------------------+
| PostgreSQL Database |
| Lost & Found Data   |
+---------------------+
```

---

## 3. Main Record

### Lost Item Record

| Field | Description |
|---------|-------------|
| id | Unique identifier |
| item_name | Name of the lost item |
| description | Item details |
| location_found | Where the item was found |
| date_found | Date item was found |
| status | Lost, Found, Claimed |

---

## 4. Users and Roles

### Student
- Log in to the system
- Report lost items
- View lost and found listings
- Claim matching items

### Administrator
- Log in to the system
- Manage item records
- Verify claims
- Update item status
- Remove incorrect entries

---

## 5. Track

### Web Track

The project is developed as a Web Application using:

- React
- Vite
- Supabase

Users access the system through a web browser on desktop or mobile devices.

---

## Project Map

```text
it109_emfv1
│
├── docs
│   └── architecture.md
│
├── src
│   ├── components
│   ├── pages
│   ├── services
│   └── App.jsx
│
├── public
│
├── package.json
├── vite.config.js
└── README.md
```