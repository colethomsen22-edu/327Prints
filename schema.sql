-- 327Prints Database Initialization Script
-- Run this against the "327prints" database:
--   psql -U postgres -d 327prints -f schema.sql

-- Note: "User" is double-quoted because USER is a reserved keyword in PostgreSQL.
CREATE TABLE IF NOT EXISTS "User" (
    User_ID SERIAL PRIMARY KEY,
    First_name VARCHAR(100) NOT NULL,
    Last_name VARCHAR(100) NOT NULL,
    Email_address VARCHAR(255) UNIQUE NOT NULL
);

CREATE TABLE IF NOT EXISTS Print_Job (
    Job_ID SERIAL PRIMARY KEY,
    Queue_position INTEGER,
    Current_status VARCHAR(50) NOT NULL DEFAULT 'Pending',
    Time_remaining INTEGER DEFAULT 0,
    Print_Name VARCHAR(255) NOT NULL DEFAULT 'Untitled Print',
    Requester_ID INTEGER NOT NULL REFERENCES "User"(User_ID) ON DELETE CASCADE
);