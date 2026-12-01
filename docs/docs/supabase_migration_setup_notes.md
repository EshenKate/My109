# Supabase CLI Setup and Migration Notes (Windows PowerShell)


### Install the Supabase CLI in the project if none

``` powershell
npm install supabase --save-dev
```

### Check the CLI version

``` powershell
npx supabase --version
```

**Important:** Because the CLI is installed in the project, use
`npx supabase ...` rather than `supabase ...`. Typing `supabase` will return
 "The term 'supabase' is not recognized".

## 2. Go to the project folder
Sample 
``` powershell
cd C:\Users\Norynne\Downloads\IT109\it109_emfv1
```

Run Supabase CLI commands from this project folder.

## 3. Log in to Supabase

``` powershell
npx supabase login
```

Follow the browser sign-in process and enter the verification code when
prompted.

Result: The CLI confirmed that login was successful.

## 4. Link the local project to the remote Supabase project

``` powershell
npx supabase link --project-ref pxvacjtinprmqfbnvjbx
```

Result:

``` text
Target: project pxvacjtinprmqfbnvjbx
Finished supabase link.
```

The linked project is named `lost-and-found`.

## 5. Create a new migration / if none

``` powershell
npx supabase migration new new-migration
```

Result:

``` text
Created new migration at supabase\migrations\20261124120533_new-migration.sql
```

Open the generated SQL file under `supabase/migrations/` and put the new
database changes in that file.

## 6. Push migrations to the remote project

To push to the linked online project, use:

``` powershell
npx supabase db push --remote
```

Result observed:

``` text
Target: project lost-and-found (pxvacjtinprmqfbnvjbx) · production
Apply 1 migration ...
Applying migration 001_init.sql...
Finished supabase db push.
```

## 7. Check migration history

``` powershell
npx supabase migration list --remote
```

Result observed: 
Sample 

``` text
Local | Remote | Time (UTC)
------|--------|------------
001   | 001    | 001
```

This confirms that migration `001` appears in both the local and remote
migration history.

## 8. Important rules for future database updates

-   If `001_init.sql` has already been applied to the remote database,
    do not edit it to make new changes.

-   Create a new migration for each later database change:

    ``` powershell
    npx supabase migration new describe_your_change
    ```

-   Put only the new changes in the newly generated migration file.

-   Push to the linked online project with:

    ``` powershell
    npx supabase db push --remote
    ```

-   Check the history with:

    ``` powershell
    npx supabase migration list --remote
    ```

-   `npx supabase db push` without `--remote` targets the local Supabase
    stack. It requires the local stack (and Docker) to be running.

-   Be careful with `DROP TABLE`, `DROP POLICY`, and other destructive
    SQL. Dropping a table deletes its records; `CASCADE` can also remove
    dependent objects. Back up important data before applying
    destructive migrations.

## Quick command reference

``` powershell
# Check CLI version
npx supabase --version

# Log in
npx supabase login

# Link project
npx supabase link --project-ref pxvacjtinprmqfbnvjbx

# Create a migration
npx supabase migration new migration_name

# Push to remote
npx supabase db push --remote

# Check remote migration history
npx supabase migration list --remote
```
