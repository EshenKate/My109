# Architecture Documentation

## Architecture Choice

The CSU Lost & Found System uses a client-server architecture.

### Frontend
- React
- Vite

### Backend
- Supabase

### Database
- PostgreSQL (Supabase)

The React frontend communicates with Supabase to store and retrieve Lost & Found records.

---

## System Architecture Diagram

```text
+-------------------+
|   React Frontend  |
|     (Vite)        |
+---------+---------+
          |
          v
+-------------------+
|     Supabase      |
| Authentication    |
| Database API      |
+---------+---------+
          |
          v
+-------------------+
| PostgreSQL DB     |
| Lost & Found Data |
+-------------------+
```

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
├── .env
├── package.json
├── vite.config.js
└── README.md
```