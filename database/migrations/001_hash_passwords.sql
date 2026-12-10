--
-- Migration: 001_hash_passwords.sql
-- Purpose: Upgrade all plain-text passwords to BCrypt hashes
--
-- ⚠️  IMPORTANT: Run this migration ONLY AFTER the new code with BCrypt support is live.
--
-- This migration ensures that any remaining plain-text passwords in the database
-- (users who haven't logged in since the BCrypt deployment) are hashed.
--
-- The application code supports transitional login:
-- - Hashed passwords: Verified with BCrypt
-- - Plain-text passwords: Verified with constant-time comparison, then upgraded to BCrypt on login
--
-- This migration covers users who don't log in frequently.
--

-- Enable pgcrypto extension for crypt() function
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Hash all plain-text passwords using BCrypt (cost factor 10)
-- Only updates passwords that are NOT already BCrypt-hashed (prefix check)
UPDATE users 
SET password = crypt(password, gen_salt('bf', 10)) 
WHERE password NOT LIKE '$2%';

-- Verification query (run after migration):
-- SELECT 
--     COUNT(*) as total_users,
--     COUNT(CASE WHEN password LIKE '$2%' THEN 1 END) as hashed_users,
--     COUNT(CASE WHEN password NOT LIKE '$2%' AND password IS NOT NULL THEN 1 END) as plaintext_users,
--     COUNT(CASE WHEN password IS NULL THEN 1 END) as null_passwords
-- FROM users;
