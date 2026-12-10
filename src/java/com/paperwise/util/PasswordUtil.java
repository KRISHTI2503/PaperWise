package com.paperwise.util;

import org.mindrot.jbcrypt.BCrypt;

import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Password hashing and verification utility using BCrypt.
 * 
 * Supports transitional migration from plain-text passwords:
 * - New passwords are hashed with BCrypt
 * - Legacy plain-text passwords are detected and upgraded on successful login
 */
public class PasswordUtil {

    private static final Logger LOGGER = Logger.getLogger(PasswordUtil.class.getName());

    // BCrypt cost factor (2^10 = 1024 rounds)
    private static final int BCRYPT_COST = 10;

    // BCrypt hash prefixes
    private static final String BCRYPT_PREFIX_2A = "$2a$";
    private static final String BCRYPT_PREFIX_2B = "$2b$";
    private static final String BCRYPT_PREFIX_2Y = "$2y$";

    /**
     * Maximum password length supported by BCrypt.
     * BCrypt ignores everything after 72 bytes.
     */
    public static final int MAX_PASSWORD_LENGTH = 72;

    /**
     * Hash a plain-text password using BCrypt.
     * 
     * @param plainPassword The plain-text password to hash
     * @return BCrypt hash of the password
     * @throws IllegalArgumentException if plainPassword is null or empty
     */
    public static String hash(String plainPassword) {
        if (plainPassword == null || plainPassword.isEmpty()) {
            throw new IllegalArgumentException("Password must not be null or empty");
        }

        // BCrypt only uses the first 72 bytes, but we enforce this at input validation
        return BCrypt.hashpw(plainPassword, BCrypt.gensalt(BCRYPT_COST));
    }

    /**
     * Check if a stored password value is BCrypt-hashed.
     * 
     * @param storedPassword The stored password value from database
     * @return true if the value is BCrypt-hashed, false if plain-text or null
     */
    public static boolean isHashed(String storedPassword) {
        if (storedPassword == null) {
            return false;
        }

        return storedPassword.startsWith(BCRYPT_PREFIX_2A)
                || storedPassword.startsWith(BCRYPT_PREFIX_2B)
                || storedPassword.startsWith(BCRYPT_PREFIX_2Y);
    }

    /**
     * Verify a plain-text password against a stored password value.
     * 
     * Handles both BCrypt-hashed and legacy plain-text passwords:
     * - For hashed passwords: uses BCrypt.checkpw
     * - For plain-text passwords: uses constant-time comparison
     * 
     * @param plainPassword The plain-text password to verify
     * @param storedPassword The stored password value (hashed or plain-text)
     * @return true if passwords match, false otherwise
     */
    public static boolean verify(String plainPassword, String storedPassword) {
        if (plainPassword == null || storedPassword == null) {
            return false;
        }

        if (isHashed(storedPassword)) {
            // BCrypt-hashed password - use BCrypt verification
            try {
                return BCrypt.checkpw(plainPassword, storedPassword);
            } catch (Exception e) {
                // Malformed hash - log and return false
                LOGGER.log(Level.WARNING, "Malformed BCrypt hash detected", e);
                return false;
            }
        } else {
            // Legacy plain-text password - constant-time comparison
            return constantTimeEquals(plainPassword, storedPassword);
        }
    }

    /**
     * Constant-time string comparison to prevent timing attacks.
     * Uses MessageDigest.isEqual on UTF-8 bytes.
     * 
     * @param a First string
     * @param b Second string
     * @return true if strings are equal
     */
    private static boolean constantTimeEquals(String a, String b) {
        if (a == null || b == null) {
            return a == b;
        }

        byte[] aBytes = a.getBytes(java.nio.charset.StandardCharsets.UTF_8);
        byte[] bBytes = b.getBytes(java.nio.charset.StandardCharsets.UTF_8);

        return java.security.MessageDigest.isEqual(aBytes, bBytes);
    }
}
