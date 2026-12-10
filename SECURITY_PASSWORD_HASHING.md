# Password Hashing Implementation - Security Upgrade

## Overview

This document describes the BCrypt password hashing implementation for PaperWise, upgrading from plain-text password storage to industry-standard secure hashing.

## Implementation Details

### Library Used

- **Library**: jBCrypt 0.4 (org.mindrot:jbcrypt)
- **Source**: Maven Central (https://repo1.maven.org/maven2/org/mindrot/jbcrypt/0.4/jbcrypt-0.4.jar)
- **Algorithm**: BCrypt with cost factor 10 (2^10 = 1024 rounds)
- **Downloaded in**: Dockerfile builder stage (line 18-22)
- **Included in WAR**: /WEB-INF/lib/jbcrypt-0.4.jar

### Core Components

#### 1. PasswordUtil (`src/java/com/paperwise/util/PasswordUtil.java`)

**Purpose**: Centralized password hashing and verification utility.

**Key Methods**:
- `hash(String plainPassword)` - Hash a plain-text password using BCrypt
- `verify(String plainPassword, String storedPassword)` - Verify password (supports both hashed and legacy plain-text)
- `isHashed(String storedPassword)` - Check if a password is BCrypt-hashed (checks for $2a$, $2b$, $2y$ prefixes)

**Security Features**:
- BCrypt cost factor: 10 (1024 rounds)
- Constant-time comparison for plain-text passwords (prevents timing attacks)
- Graceful handling of malformed hashes (returns false instead of throwing exception)

#### 2. RegisterServlet Updates

**Changes**:
- Hashes passwords before database insert: `PasswordUtil.hash(password)`
- Enforces 72-character maximum (BCrypt limit) on server-side
- Updated validation to reject passwords > 72 characters

#### 3. register.jsp Updates

**Changes**:
- Added `maxlength="72"` to password inputs
- Updated pattern: `^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,72}$`
- Updated helper text: "8-72 characters with..."

#### 4. UserDAO Updates

**Method**: `validateLogin(String username, String password)`

**Old Behavior** (INSECURE):
```java
SELECT 1 FROM users WHERE username = ? AND password = ?
```
Compared passwords in SQL, exposed timing attacks, incompatible with hashing.

**New Behavior** (SECURE):
1. Fetch user by username only
2. Verify password in Java using `PasswordUtil.verify()`
3. If valid AND plain-text: Upgrade to BCrypt hash immediately (transitional migration)
4. Generic error message for both "user not found" and "wrong password" (prevents username enumeration)

**Transitional Migration**:
```java
if (isValid && !PasswordUtil.isHashed(storedPassword)) {
    // Password matched but it's plain-text - upgrade to BCrypt
    String hashedPassword = PasswordUtil.hash(password);
    upgradePasswordHash(connection, userId, hashedPassword);
}
```

#### 5. LoginServlet Updates

**Security Improvements**:
- **Removed debug logging**: Deleted all `System.out.println()` statements that printed usernames and password presence
- **Session fixation protection**: Added `request.changeSessionId()` after successful authentication
- **Generic error messages**: "Invalid username or password" for both cases (prevents username enumeration)

**Logging**:
- Kept exception logging at SEVERE level (passwords never logged)
- Removed username from error messages

### Transitional Support

The implementation supports **gradual migration** without requiring a database migration upfront:

1. **New registrations**: Passwords hashed immediately
2. **Existing users (plain-text passwords)**: 
   - Login works with plain-text verification
   - On successful login, password is upgraded to BCrypt hash
   - Upgrade happens transparently in background
3. **Already hashed passwords**: Verified normally with BCrypt

This means:
- ✅ Zero downtime migration
- ✅ No user action required
- ✅ Existing admin accounts work immediately
- ✅ All passwords eventually migrated through natural login activity

### Database Migration

**File**: `database/migrations/001_hash_passwords.sql`

**Purpose**: Hash any remaining plain-text passwords (users who haven't logged in since deployment).

**When to Run**: ONLY AFTER the new code is deployed and live.

**What It Does**:
```sql
CREATE EXTENSION IF NOT EXISTS pgcrypto;
UPDATE users 
SET password = crypt(password, gen_salt('bf', 10)) 
WHERE password NOT LIKE '$2%';
```

**Why It's Safe**:
- Only updates passwords WITHOUT the BCrypt prefix
- Idempotent (can be run multiple times safely)
- Uses PostgreSQL's native `crypt()` function with BCrypt

### Code Changes Summary

**Files Modified**:
1. `Dockerfile` - Download jBCrypt, add to compile classpath, include in WAR
2. `src/java/com/paperwise/util/PasswordUtil.java` - NEW FILE
3. `src/java/com/paperwise/servlet/RegisterServlet.java` - Hash passwords, enforce 72-char limit
4. `web/register.jsp` - Add maxlength="72", update pattern and helper text
5. `src/java/com/paperwise/dao/UserDAO.java` - New validateLogin() with transitional support
6. `src/java/com/paperwise/servlet/LoginServlet.java` - Remove debug logging, add session fixation protection
7. `database/migrations/001_hash_passwords.sql` - NEW FILE

**Files NOT Modified**:
- No Firebase-related changes (Firebase users already have NULL passwords, which is correct)
- No UI/UX changes beyond password field validation
- No other servlets or features affected

### Other Password References Found

**Searched for**: All references to `users.password` in SQL queries and password handling code.

**Found**:
1. ✅ `UserDAO.getUserByUsername()` - Reads password for verification (HANDLED)
2. ✅ `UserDAO.getUserById()` - Reads password in mapRow() (NO ACTION NEEDED - just fetches User object)
3. ✅ `UserDAO.getUserByEmail()` - Reads password in mapRow() (NO ACTION NEEDED)
4. ✅ `UserDAO.getUserByFirebaseUid()` - Reads password in mapRow() (NO ACTION NEEDED)
5. ✅ `UserDAO.registerUser()` - Writes password (HANDLED - now receives pre-hashed password from RegisterServlet)
6. ✅ `UserDAO.registerGoogleUser()` - Sets password to NULL for Firebase users (CORRECT - no change needed)
7. ✅ `UserDAO.linkFirebaseAccount()` - Only updates firebase_uid, doesn't touch password (NO ACTION NEEDED)
8. ✅ `UserDAO.upgradePasswordHash()` - NEW METHOD - Updates plain-text to hashed during transitional migration

**Conclusion**: All password-related code has been reviewed and handled appropriately.

## Testing

### Test Suite: `test/PasswordUtilTest.java`

A simple test class with 7 test cases, runnable with plain `javac` and `java`.

**Test Cases**:
1. ✅ Hash and verify round trip - Verifies BCrypt hash/verify works correctly
2. ✅ Wrong password rejection - Ensures incorrect passwords are rejected
3. ✅ Legacy plain-text password - Validates transitional plain-text support
4. ✅ Malformed hash handling - Ensures graceful failure for bad hashes
5. ✅ 72-character password - Tests BCrypt's 72-byte limit
6. ✅ isHashed detection - Validates $2a$, $2b$, $2y$ prefix detection
7. ✅ Null handling - Ensures null safety

**Test Results**:
```
============================================================
PasswordUtil Test Suite
============================================================
Test 1: Hash and verify round trip
  Hashed and verified successfully ✓
Test 2: Wrong password rejection
  Wrong password correctly rejected ✓
Test 3: Legacy plain-text password
  Legacy plain-text password handling correct ✓
Test 4: Malformed hash handling
  Malformed hash correctly rejected ✓
Test 5: 72-character password (BCrypt limit)
  72-character password handled correctly ✓
Test 6: isHashed detection
  isHashed detection working correctly ✓
Test 7: Null handling
  Null handling correct ✓
============================================================
Test Results:
  Total:  7
  Passed: 7 ✓
  Failed: 0
============================================================
```

**How to Run Tests**:
```powershell
# Windows PowerShell
javac -cp "lib/jbcrypt-0.4.jar" -d test src/java/com/paperwise/util/PasswordUtil.java
javac -cp "lib/jbcrypt-0.4.jar;test" test/PasswordUtilTest.java
java -cp "lib/jbcrypt-0.4.jar;test" PasswordUtilTest
```

```bash
# Linux/Mac
javac -cp lib/jbcrypt-0.4.jar -d test src/java/com/paperwise/util/PasswordUtil.java
javac -cp lib/jbcrypt-0.4.jar:test test/PasswordUtilTest.java
java -cp lib/jbcrypt-0.4.jar:test PasswordUtilTest
```

## Deployment Instructions

### Step 1: Deploy New Code

1. Push the `password-hashing` branch to GitHub
2. Deploy to Render (triggers Docker build)
3. Docker build will:
   - Download jBCrypt 0.4 from Maven Central
   - Compile PasswordUtil with jBCrypt in classpath
   - Include jBCrypt JAR in WAR file at WEB-INF/lib/
   - Verify jBCrypt is in WAR (build fails if missing)

### Step 2: Verify Deployment

1. Test new user registration (should succeed)
2. Test login with existing admin account (should succeed - transitional support)
3. Check logs for "Password upgraded to BCrypt for user ID: X" messages

### Step 3: Run Database Migration (Optional)

**When**: After code is live and stable (wait days/weeks for natural migration).

**Why**: Hash remaining plain-text passwords for users who haven't logged in.

**How**:
```sql
-- Connect to Neon database
psql postgresql://user:pass@host/db?sslmode=require

-- Run migration
\i database/migrations/001_hash_passwords.sql

-- Verify results
SELECT 
    COUNT(*) as total_users,
    COUNT(CASE WHEN password LIKE '$2%' THEN 1 END) as hashed_users,
    COUNT(CASE WHEN password NOT LIKE '$2%' AND password IS NOT NULL THEN 1 END) as plaintext_users,
    COUNT(CASE WHEN password IS NULL THEN 1 END) as null_passwords
FROM users;
```

Expected result: `plaintext_users` should be 0.

## Security Benefits

### Before (Plain-Text Passwords)

❌ Passwords stored in database as-is  
❌ Database breach exposes all passwords  
❌ SQL injection could reveal passwords  
❌ Timing attacks possible (SQL comparison)  
❌ Username enumeration possible (different error messages)  

### After (BCrypt Hashing)

✅ Passwords hashed with BCrypt (cost factor 10)  
✅ Database breach only exposes hashes (computationally infeasible to reverse)  
✅ SQL injection cannot reveal passwords (verification in Java)  
✅ Timing attacks mitigated (constant-time comparison for legacy passwords)  
✅ Username enumeration prevented (generic error messages)  
✅ Session fixation prevented (changeSessionId() on login)  
✅ No debug logging of sensitive data  

## Remaining Security TODOs

This implementation addresses **password storage security**. Other security improvements from PROJECT_REPORT.md:

1. ⏳ CSRF protection (tokens for all state-changing operations)
2. ⏳ XSS protection (output escaping with c:out)
3. ⏳ Secure cookie flag (set to true in production)
4. ⏳ Rate limiting (prevent brute force attacks)

## Backward Compatibility

✅ **100% backward compatible** - Existing plain-text passwords work during transition.

**Admin Account**:
- Existing admin with plain-text password: ✅ Logs in successfully
- On first login: Password upgraded to BCrypt automatically
- Subsequent logins: Uses BCrypt verification

**Student Accounts**:
- Same transitional behavior as admin
- No action required from users
- Transparent upgrade on login

## Technical Details

### BCrypt Parameters

- **Cost Factor**: 10 (1024 rounds)
- **Why 10**: Balance between security and performance (recommended minimum is 10 as of 2024)
- **Hash Format**: `$2a$10$<22-char salt><31-char hash>`
- **Total Length**: ~60 characters

### Password Length Limits

- **Minimum**: 8 characters (enforced in RegisterServlet and register.jsp)
- **Maximum**: 72 characters (BCrypt limit - enforced in RegisterServlet and register.jsp)
- **Why 72**: BCrypt uses Blowfish cipher with 72-byte key limit
- **Enforcement**: Both client-side (HTML5 maxlength) and server-side validation

### Constant-Time Comparison

For legacy plain-text passwords, we use `MessageDigest.isEqual()`:
```java
byte[] aBytes = a.getBytes(StandardCharsets.UTF_8);
byte[] bBytes = b.getBytes(StandardCharsets.UTF_8);
return MessageDigest.isEqual(aBytes, bBytes);
```

This prevents timing attacks during the transitional period.

## Compilation

The project compiles exactly as the Dockerfile does:

```bash
# Download dependencies
curl -fsSL -o /jdbc/postgresql-42.7.10.jar https://repo1.maven.org/maven2/org/postgresql/postgresql/42.7.10/postgresql-42.7.10.jar
curl -fsSL -o /jbcrypt/jbcrypt-0.4.jar https://repo1.maven.org/maven2/org/mindrot/jbcrypt/0.4/jbcrypt-0.4.jar

# Build classpath
TOMCAT_CP=$(find /tomcat-lib -name 'servlet-api.jar' -o -name 'jsp-api.jar' -o -name 'el-api.jar' -o -name 'annotations-api.jar' -o -name 'websocket-api.jar' | tr '\n' ':')
JDBC_CP="/jdbc/postgresql-42.7.10.jar"
JBCRYPT_CP="/jbcrypt/jbcrypt-0.4.jar"
FULL_CP="${TOMCAT_CP}${JDBC_CP}:${JBCRYPT_CP}"

# Compile
find src/java -name '*.java' > sources.txt
javac --release 17 -encoding UTF-8 -d /war/WEB-INF/classes -cp "$FULL_CP" @sources.txt

# Copy jBCrypt to WEB-INF/lib
cp /jbcrypt/jbcrypt-0.4.jar /war/WEB-INF/lib/

# Build WAR
cd /war && jar -cf /ROOT.war .

# Verify jBCrypt in WAR
jar tf /ROOT.war | grep "WEB-INF/lib/jbcrypt-0.4.jar"
```

## Git Commit History

Branch: `password-hashing` (created from `main`)

All changes committed and pushed to this branch.

---

**Status**: ✅ Implementation complete and tested  
**Security Level**: HIGH - Industry-standard password hashing  
**Breaking Changes**: None - fully backward compatible  
**Testing**: 7/7 tests passed  
