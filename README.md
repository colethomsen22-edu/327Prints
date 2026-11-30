# 327Prints — Luter 327 Lab Management Dashboard

**327Prints** is a web-based 3D print lab management system designed for Christopher Newport University's Luter 327 Lab. It combines a PostgreSQL-backed print queue, a student intake form, an operator control center, automated SendGrid completion emails, and real-time Bambu Lab dual-printer monitoring (live RTSPS video feeds via FFmpeg and live MQTT telemetry).

This guide walks through setting up the entire project from scratch on **Windows**, **macOS**, or **Linux**, assuming no prior software is installed.

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [Prerequisites & Software Installation](#2-prerequisites--software-installation)
3. [Clone the Repository](#3-clone-the-repository)
4. [Python Environment Setup](#4-python-environment-setup)
5. [PostgreSQL Database Setup](#5-postgresql-database-setup)
6. [Environment Variables (`.env`) & Demo Mode](#6-environment-variables-env--demo-mode)
7. [Bambu Lab Printer Setup (LAN-Only Mode)](#7-bambu-lab-printer-setup-lan-only-mode)
8. [Running the Application & Feature Walkthrough](#8-running-the-application--feature-walkthrough)
9. [Returning Printers to Original Settings](#9-returning-printers-to-original-settings)
10. [Troubleshooting](#10-troubleshooting)

---

## 1. System Overview

- **Backend:** Python 3, Flask, `psycopg2` (PostgreSQL), `paho-mqtt` (Printer Telemetry), `subprocess` + FFmpeg (RTSPS-to-MJPEG Live Video), SendGrid API (Email Notifications).
- **Frontend:** HTML5, Bootstrap 5, Vanilla JavaScript with lazy-loaded tabbed video streams.
- **Database:** PostgreSQL (`"User"` and `Print_Job` tables).

---

## 2. Prerequisites & Software Installation

You will need four tools installed on your machine: **Git**, **Python 3**, **PostgreSQL**, and **FFmpeg**. Follow the instructions for your operating system below.

### Windows (10 / 11)

1. **Git:**
   - Download and run the installer from [git-scm.com/download/win](https://git-scm.com/download/win).
   - Accept the default options during installation.
2. **Python 3:**
   - Download the latest Python 3 installer from [python.org/downloads](https://www.python.org/downloads/).
   - **IMPORTANT:** On the first screen of the installer, check the box that says **"Add python.exe to PATH"** before clicking *Install Now*.
3. **PostgreSQL:**
   - Download the installer from [enterprisedb.com/downloads/postgres-postgresql-downloads](https://www.enterprisedb.com/downloads/postgres-postgresql-downloads).
   - Run the installer, keep the default port (`5432`), and **remember the `postgres` superuser password** you create during setup.
   - Add PostgreSQL's `bin` folder (typically `C:\Program Files\PostgreSQL\<version>\bin`) to your Windows System `PATH` environment variable so you can use `psql` in PowerShell.
4. **FFmpeg (Required for live printer camera feeds):**
   - Open **PowerShell** and run:
     ```powershell
     winget install Gyan.FFmpeg
     ```
   - Close and reopen PowerShell after installation so your `PATH` refreshes.

---

### macOS

The easiest way to install all prerequisites on macOS is via **Homebrew**.

1. **Install Homebrew** (if not already installed):
   - Open **Terminal** and run:
     ```bash
     /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
     ```
   - Follow any post-install instructions printed in the terminal to add `brew` to your `PATH`.
2. **Install Git, Python, PostgreSQL, and FFmpeg:**
   ```bash
   brew install git python postgresql@16 ffmpeg
   ```
3. **Start the PostgreSQL Service:**
   ```bash
   brew services start postgresql@16
   ```

---

### Linux (Ubuntu / Debian)

Open a terminal and run the following commands to install all required packages:

```bash
sudo apt update
sudo apt install -y git python3 python3-pip python3-venv postgresql postgresql-contrib ffmpeg
```

Ensure the PostgreSQL service is running:

```bash
sudo systemctl enable --now postgresql
```

---

## 3. Clone the Repository

Open your terminal (PowerShell on Windows, Terminal on macOS/Linux), navigate to where you want to store the project, and clone the repository:

```bash
git clone https://github.com/colethomsen22-edu/327Prints.git
cd 327Prints
```

---

## 4. Python Environment Setup

Create an isolated virtual environment and install the project dependencies.

### Windows (PowerShell)

```powershell
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

*(If PowerShell blocks script execution, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` first, then re-run the activate command.)*

### macOS & Linux

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

---

## 5. PostgreSQL Database Setup

Create a database named `327prints` and initialize the tables using the included `schema.sql` file.

### Windows (PowerShell)

```powershell
psql -U postgres -c "CREATE DATABASE \"327prints\";"
psql -U postgres -d 327prints -f schema.sql
```
*(Enter the `postgres` password you created during installation when prompted.)*

### macOS

```bash
createdb 327prints
psql -d 327prints -f schema.sql
```

*(Note: On macOS Homebrew installs, your PostgreSQL username is typically your macOS login username with no password. You can check it by running `whoami`.)*

### Linux (Ubuntu / Debian)

Set a password for the default `postgres` user (replace `your_secure_password` with a password of your choice), create the database, and load the schema:

```bash
sudo -u postgres psql -c "ALTER USER postgres WITH PASSWORD 'your_secure_password';"
sudo -u postgres createdb 327prints
sudo -u postgres psql -d 327prints -f schema.sql
```

---

## 6. Environment Variables (`.env`) & Demo Mode

Create a file named `.env` in the root `327Prints` directory (the same folder as `app.py`). **Never commit this file to Git.**

Copy and paste the following template into `.env` and fill in your values:

```env
# ==========================================
# POSTGRESQL DATABASE CONFIGURATION
# ==========================================
DB_NAME=327prints
DB_USER=postgres
DB_PASS=your_database_password
DB_HOST=localhost
DB_PORT=5432

# ==========================================
# SENDGRID EMAIL NOTIFICATIONS (Optional for Demo Mode)
# ==========================================
SENDGRID_API_KEY=
SENDER_EMAIL=noreply@327prints.cnu.edu

# ==========================================
# BAMBU LAB PRINTER 1 - X1C (Optional for Demo Mode)
# ==========================================
BAMBU_HOST=
BAMBU_SERIAL=
BAMBU_ACCESS_CODE=

# ==========================================
# BAMBU LAB PRINTER 2 - P1P (Optional for Demo Mode)
# ==========================================
BAMBU_HOST_2=
BAMBU_SERIAL_2=
BAMBU_ACCESS_CODE_2=
```

> **Note for macOS Users:** If you installed PostgreSQL via Homebrew without setting a password, set `DB_USER` to your macOS username (from `whoami`) and leave `DB_PASS=` blank.

### Running in Local-Only / Demo Mode (No Printers or SendGrid Needed)

If you are evaluating or testing this project without access to physical Bambu Lab printers or a SendGrid account:
- **Leave `SENDGRID_API_KEY` and all `BAMBU_*` fields blank** in your `.env` file.
- The application is designed to handle missing credentials gracefully:
  - The **Public Queue**, **Print Intake Form**, **Operator Dashboard**, **User Management Modal**, and **Email Preview** pages will all function completely using your local PostgreSQL database.
  - Printer status cards will display `CONNECTING...` and skip MQTT/FFmpeg connections without crashing the server.
  - Clicking **Mark Done** on a print job will update the database status and safely log `SendGrid API key missing; email skipped.` in the terminal instead of throwing an error.

---

## 7. Bambu Lab Printer Setup (LAN-Only Mode)

To connect live camera feeds and telemetry from physical Bambu Lab printers:

### Networking & University Firewalls
University Wi-Fi networks frequently block local peer-to-peer traffic and custom ports required by Bambu Lab printers:
- **Port `8883`** (MQTT over TLS — Telemetry)
- **Port `322`** (RTSPS — Live Camera Stream)

For reliable operation on campus, connect the host computer and both printers to a **dedicated local router or mobile hotspot**.

### Enabling LAN-Only Mode & Gathering Credentials

1. On the printer's physical touchscreen, go to **Settings** → **Network** (or **WLAN**).
2. Connect the printer to the same local network/hotspot as the host computer.
3. Toggle **LAN Only Mode** to **ON**.
4. Record the following three values displayed on the screen and add them to your `.env` file (ensure there are **no trailing spaces**):
   - **IP Address** → `BAMBU_HOST` (or `BAMBU_HOST_2`)
   - **Access Code** (8-character code) → `BAMBU_ACCESS_CODE` (or `BAMBU_ACCESS_CODE_2`)
   - **Serial Number** (found under **Settings** → **Device** → **Serial Number**) → `BAMBU_SERIAL` (or `BAMBU_SERIAL_2`)

> **Known Issue (Bambu Lab X1 Carbon):** On X1C printers, the LAN access code and account-binding behavior can currently be unreliable when switching between LAN-Only Mode and cloud connectivity. If you ever need to re-pair an X1C to a Bambu Lab account for use with **Bambu Handy** and **Bambu Studio**, do not rely on the access code—instead, scan the **QR code** displayed on the printer's screen using the **Bambu Handy** mobile app.

---

## 8. Running the Application & Feature Walkthrough

Make sure your Python virtual environment is activated, then start the Flask server:

### Windows
```powershell
python app.py
```

### macOS & Linux
```bash
python3 app.py
```

Once running, open your web browser to `http://127.0.0.1:5000`.

### Application Routes & Demo Walkthrough

1. **Public Queue (`http://127.0.0.1:5000/`)**
   - Displays the live print queue from PostgreSQL alongside tabbed live camera feeds and telemetry for Printer 1 and Printer 2.
2. **Submit a Print Job (`http://127.0.0.1:5000/intake`)**
   - Fill out First Name, Last Name, Email Address, Print Name, and Filament Type, then click **Submit to Queue**.
   - The backend automatically matches existing users by email or creates a new user record, then appends the print job to the queue.
3. **Operator Dashboard (`http://127.0.0.1:5000/operator`)**
   - View all active print jobs alongside live printer telemetry.
   - Click **Manage Users** to view all User IDs and edit user first/last names directly in the database.
   - Click **Start Print** to update a job's status to `Printing`.
   - Click **Mark Done** to mark a job as `Completed` and automatically dispatch a SendGrid pickup notification email (if configured).
4. **Email Template Preview (`http://127.0.0.1:5000/email-preview/1`)**
   - Replace `1` with any valid `Job_ID` from your database to preview the formatted completion notification template in the browser.

---

## 9. Returning Printers to Original Settings

When you are finished using **327Prints** and want to restore the Bambu Lab printers to their original cloud-connected settings (for normal use with Bambu Studio and Bambu Handy):

1. **Disable LAN-Only Mode:**
   - On the printer's touchscreen, navigate to **Settings** → **Network** (or **WLAN**).
   - Toggle **LAN Only Mode** to **OFF**.
2. **Reconnect to the Original Network:**
   - Select your lab's standard Wi-Fi network and re-enter the Wi-Fi password if prompted.
3. **Re-Pair to a Bambu Lab Account (Recommended Method):**
   - Navigate to **Settings** → **Account** on the printer touchscreen.
   - If the printer is logged out, select **Log In** to display the pairing **QR Code** on the screen.
   - Open the **Bambu Handy** app on your phone, tap **Devices** → **+ (Add Printer)**, and **scan the QR code** on the printer screen.
   - Once bound through Bambu Handy, the printer will automatically reappear in **Bambu Studio** when signed into the same account.

---

## 10. Troubleshooting

- **`Address already in use` (Port 5000):**
  - Another process (or a previous Flask instance) is using port 5000.
  - **Linux / macOS:** Run `fuser -k 5000/tcp` (or `lsof -i :5000` followed by `kill -9 <PID>`).
  - **Windows (PowerShell):** Run `netstat -ano | findstr :5000`, note the PID in the last column, and run `taskkill /PID <PID> /F`.
  - Alternatively, change the last line of `app.py` to `app.run(debug=True, port=5001)`.
- **`401 Unauthorized` in FFmpeg logs:**
  - The `BAMBU_ACCESS_CODE` (or `BAMBU_ACCESS_CODE_2`) in `.env` does not match the 8-digit code shown on the printer's screen.
- **Camera works, but Telemetry stays on `CONNECTING...`:**
  - Double-check `BAMBU_SERIAL` (or `BAMBU_SERIAL_2`) in `.env` for typos or accidental trailing spaces. Serial numbers are case-sensitive.
- **Database Connection Error (`psycopg2.OperationalError`):**
  - Verify that PostgreSQL is running and that `DB_NAME`, `DB_USER`, `DB_PASS`, `DB_HOST`, and `DB_PORT` in `.env` match your local setup.