# Wireframes

Low-fidelity wireframes for the CSU Lost & Found web app. The matching screens live
in `src/pages/` and load their data from Supabase through `src/services/`.

## 1. Sign In / Sign Up (`src/components/AuthForm.jsx`)

```text
+----------------------------------------+
|              Sign In                   |
|          CSU Lost & Found              |
|                                        |
|  [ error / info message area       ]   |
|                                        |
|  Email                                 |
|  [ e.g. john.doe@carsu.edu.ph ]   |
|  Password                              |
|  [ Your password                   ]   |
|                                        |
|  [            Log In               ]   |
|                                        |
|     Need an account? Sign Up           |
+----------------------------------------+
```

## 2. Dashboard (`src/pages/Dashboard.jsx`)

```text
+--------------------------------------------------------------+
| CSU Lost & Found                     user@email   [Log Out]  |
|--------------------------------------------------------------|
| [Dashboard] [Records List] [Report Item]                     |
|--------------------------------------------------------------|
| Dashboard                                                    |
|  +----------+ +----------+ +---------------+ +----------+    |
|  |   24     | |   15     | |      6        | |    3     |    |
|  | Total    | | Open     | | Pending Claims| | Returned |    |
|  +----------+ +----------+ +---------------+ +----------+    |
|                                                              |
|  Recently Reported                             [View all]    |
|  - Black Umbrella                                  (open)    |
|  - Student ID                                   (claimed)    |
|  - Blue Water Bottle                               (open)    |
|                                                              |
|  +--------------------------------------------------------+  |
|  |        [ Chart placeholder: items per week ]           |  |
|  +--------------------------------------------------------+  |
|  [ + Report an Item ]                                        |
+--------------------------------------------------------------+
```

## 3. Records List (`src/pages/RecordsList.jsx`)

```text
+--------------------------------------------------------------+
| Records List                                                 |
| [ Search items...                     ] [ All statuses  v ]  |
|                                                              |
|  +----------------+  +----------------+  +----------------+  |
|  |   [ photo ]    |  |   [ photo ]    |  |   [ photo ]    |  |
|  | Title   (open) |  | Title (claimed)|  | Title   (open) |  |
|  | description... |  | description... |  | description... |  |
|  | Reported date  |  | Reported date  |  | Reported date  |  |
|  |       [Claim]  |  |       [Claim]  |  |       [Claim]  |  |
|  +----------------+  +----------------+  +----------------+  |
+--------------------------------------------------------------+
```

## 4. Report Item (`src/pages/ReportItem.jsx`)

```text
+--------------------------------------------------------------+
| Report an Item                                               |
|  Item name                                                   |
|  [ e.g. Black umbrella                                    ]  |
|  Description                                                 |
|  [ Color, brand, where and when it was found...           ]  |
|  [                                                        ]  |
|  Photo (optional)                                            |
|  +- - - - - - - - - - - - - - - - - - - - - - - - - - - -+   |
|  |              [ Upload photo placeholder ]             |   |
|  +- - - - - - - - - - - - - - - - - - - - - - - - - - - -+   |
|                                  [Cancel] [Submit Report]    |
+--------------------------------------------------------------+
```
