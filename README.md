# Smart Campus

A C++ app made with raylib, raygui and MariaDB.

Works on Windows 10 / 11.

---

## How to run (3 steps)

### Step 1: Install MariaDB Server

The app needs a database server. Download and install it from:

https://mariadb.org/download/

Remember the root password you choose.

### Step 2: Download the project

Open PowerShell and run:

    git clone https://github.com/YOUR-USERNAME/YOUR-REPO.git
    cd YOUR-REPO

### Step 3: Run the setup script

    powershell -ExecutionPolicy Bypass -File .\setup.ps1

Wait until it finishes. The first time takes several minutes.

The script will automatically:

- install Git, CMake and the MinGW compiler if you don't have them
- download raylib and MariaDB Connector/C
- build the project
- start the app

---

## Set your database password

The first time you run the script, it creates a file called `src\.env`.

1. Open `src\.env`
2. Change the values to match your database:

        DB_HOST=localhost
        DB_USER=root
        DB_PASSWORD=your_password
        DB_NAME=smart_campus
        DB_PORT=3306

3. Save the file
4. Run the setup script again

Never upload `.env` to GitHub. It contains your password.

---

## Create the database

The file `smart_campus.sql` contains all the tables and data.

Open PowerShell in the project folder and run these two commands.
Enter your MariaDB root password when asked.

    mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS smart_campus;"
    cmd /c "mysql -u root -p smart_campus < smart_campus.sql"

Make sure `DB_NAME=smart_campus` in your `src\.env` file.

If PowerShell says "mysql is not recognized":

- Open "MariaDB Command Prompt" from the Windows Start menu and run the same two commands there, or
- Open HeidiSQL (installed with MariaDB), create a database called `smart_campus`, then go to File > Run SQL file and choose `smart_campus.sql`.

---

## Run the app again later

You don't need to run setup every time. Just run:

    .\build\MyProject.exe

If you changed the code, rebuild first:

    cmake --build build

---

## Script options

Build only, don't start the app:

    .\setup.ps1 -NoRun

Delete the old build and start fresh:

    .\setup.ps1 -Clean

---

## Common problems

**"cmake is not recognized"**
Close PowerShell, open a new one, and run the setup script again.

**"Unable to find a valid Visual Studio instance"**
Run the setup script. It fixes this for you.

**"mysql.h: No such file or directory"**
Don't use the VS Code "Run Code" button. Use the setup script or `cmake --build build`.

**Font or images are missing**
Start the app with `.\build\MyProject.exe` so it can find the files next to it.

**"A .dll is missing"**
Run the app through the setup script.

**Cannot connect to the database**
Check three things:

1. MariaDB Server is running
2. The database exists
3. The values in `src\.env` are correct

---

## Folder guide

    CMakeLists.txt    build settings
    vcpkg.json        list of libraries to download
    setup.ps1         one-command setup
    .env.example      template for database settings
    src/              source code, images, font

These are created on your computer and are not on GitHub:

    build/
    vcpkg_installed/
    src/.env