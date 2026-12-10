import org.mindrot.jbcrypt.BCrypt;

/**
 * Simple test class for PasswordUtil.
 * Runs with plain javac and java (no framework required).
 * 
 * To compile and run:
 *   javac -cp ../lib/jbcrypt-0.4.jar:. PasswordUtilTest.java ../src/java/com/paperwise/util/PasswordUtil.java
 *   java -cp ../lib/jbcrypt-0.4.jar:.:../src/java PasswordUtilTest
 */
public class PasswordUtilTest {

    private static int testsRun = 0;
    private static int testsPassed = 0;
    private static int testsFailed = 0;

    public static void main(String[] args) {
        System.out.println("=".repeat(60));
        System.out.println("PasswordUtil Test Suite");
        System.out.println("=".repeat(60));
        System.out.println();

        // Test 1: Hash and verify round trip
        testHashAndVerifyRoundTrip();

        // Test 2: Wrong password
        testWrongPassword();

        // Test 3: Legacy plain-text password
        testLegacyPlainTextPassword();

        // Test 4: Malformed hash
        testMalformedHash();

        // Test 5: 72-character password (BCrypt limit)
        test72CharacterPassword();

        // Test 6: isHashed detection
        testIsHashedDetection();

        // Test 7: Null handling
        testNullHandling();

        System.out.println();
        System.out.println("=".repeat(60));
        System.out.println("Test Results:");
        System.out.println("  Total:  " + testsRun);
        System.out.println("  Passed: " + testsPassed + " ✓");
        System.out.println("  Failed: " + testsFailed + (testsFailed > 0 ? " ✗" : ""));
        System.out.println("=".repeat(60));

        if (testsFailed > 0) {
            System.exit(1);
        }
    }

    private static void testHashAndVerifyRoundTrip() {
        testsRun++;
        System.out.println("Test 1: Hash and verify round trip");

        try {
            String plainPassword = "MyP@ssw0rd!";
            String hashed = com.paperwise.util.PasswordUtil.hash(plainPassword);

            // Check hash format
            if (!hashed.startsWith("$2a$")) {
                fail("  Hash does not start with $2a$ prefix: " + hashed);
                return;
            }

            // Verify correct password
            boolean isValid = com.paperwise.util.PasswordUtil.verify(plainPassword, hashed);
            if (!isValid) {
                fail("  Verification failed for correct password");
                return;
            }

            pass("  Hashed and verified successfully");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void testWrongPassword() {
        testsRun++;
        System.out.println("Test 2: Wrong password rejection");

        try {
            String plainPassword = "CorrectP@ss!";
            String wrongPassword = "WrongP@ss!";
            String hashed = com.paperwise.util.PasswordUtil.hash(plainPassword);

            boolean isValid = com.paperwise.util.PasswordUtil.verify(wrongPassword, hashed);
            if (isValid) {
                fail("  Wrong password incorrectly verified as valid");
                return;
            }

            pass("  Wrong password correctly rejected");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void testLegacyPlainTextPassword() {
        testsRun++;
        System.out.println("Test 3: Legacy plain-text password");

        try {
            String plainPassword = "LegacyPassword123";
            // Simulate database with plain-text password
            String storedPlainText = "LegacyPassword123";

            // Should verify successfully
            boolean isValid = com.paperwise.util.PasswordUtil.verify(plainPassword, storedPlainText);
            if (!isValid) {
                fail("  Plain-text password verification failed");
                return;
            }

            // Should not be detected as hashed
            boolean isHashed = com.paperwise.util.PasswordUtil.isHashed(storedPlainText);
            if (isHashed) {
                fail("  Plain-text password incorrectly detected as hashed");
                return;
            }

            // Wrong plain-text password should fail
            boolean wrongValid = com.paperwise.util.PasswordUtil.verify("WrongPassword", storedPlainText);
            if (wrongValid) {
                fail("  Wrong plain-text password incorrectly verified");
                return;
            }

            pass("  Legacy plain-text password handling correct");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void testMalformedHash() {
        testsRun++;
        System.out.println("Test 4: Malformed hash handling");

        try {
            String plainPassword = "TestPassword";
            String malformedHash = "$2a$invalid_hash_data";

            // Should return false without throwing exception
            boolean isValid = com.paperwise.util.PasswordUtil.verify(plainPassword, malformedHash);
            if (isValid) {
                fail("  Malformed hash incorrectly verified as valid");
                return;
            }

            pass("  Malformed hash correctly rejected");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void test72CharacterPassword() {
        testsRun++;
        System.out.println("Test 5: 72-character password (BCrypt limit)");

        try {
            // Exactly 72 characters
            String password72 = "A".repeat(71) + "!";
            String hashed = com.paperwise.util.PasswordUtil.hash(password72);

            boolean isValid = com.paperwise.util.PasswordUtil.verify(password72, hashed);
            if (!isValid) {
                fail("  72-character password verification failed");
                return;
            }

            // 73 characters - BCrypt truncates to 72
            String password73 = password72 + "X";
            boolean isValidExtra = com.paperwise.util.PasswordUtil.verify(password73, hashed);
            if (!isValidExtra) {
                fail("  73-character password should match (BCrypt truncates)");
                return;
            }

            pass("  72-character password handled correctly");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void testIsHashedDetection() {
        testsRun++;
        System.out.println("Test 6: isHashed detection");

        try {
            // BCrypt hashes with different prefixes
            boolean is2a = com.paperwise.util.PasswordUtil.isHashed("$2a$10$someHashData");
            boolean is2b = com.paperwise.util.PasswordUtil.isHashed("$2b$10$someHashData");
            boolean is2y = com.paperwise.util.PasswordUtil.isHashed("$2y$10$someHashData");

            if (!is2a || !is2b || !is2y) {
                fail("  BCrypt prefix detection failed");
                return;
            }

            // Plain-text should not be detected as hashed
            boolean isPlain = com.paperwise.util.PasswordUtil.isHashed("plaintext");
            if (isPlain) {
                fail("  Plain-text incorrectly detected as hashed");
                return;
            }

            // Null should not be detected as hashed
            boolean isNull = com.paperwise.util.PasswordUtil.isHashed(null);
            if (isNull) {
                fail("  Null incorrectly detected as hashed");
                return;
            }

            pass("  isHashed detection working correctly");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void testNullHandling() {
        testsRun++;
        System.out.println("Test 7: Null handling");

        try {
            // Null password should return false (not throw exception)
            boolean nullPassword = com.paperwise.util.PasswordUtil.verify(null, "hash");
            if (nullPassword) {
                fail("  Null password incorrectly verified");
                return;
            }

            // Null stored value should return false
            boolean nullStored = com.paperwise.util.PasswordUtil.verify("password", null);
            if (nullStored) {
                fail("  Null stored value incorrectly verified");
                return;
            }

            // Both null should return false
            boolean bothNull = com.paperwise.util.PasswordUtil.verify(null, null);
            if (bothNull) {
                fail("  Both null incorrectly verified");
                return;
            }

            pass("  Null handling correct");
        } catch (Exception e) {
            fail("  Exception: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private static void pass(String message) {
        testsPassed++;
        System.out.println(message + " ✓");
        System.out.println();
    }

    private static void fail(String message) {
        testsFailed++;
        System.out.println(message + " ✗");
        System.out.println();
    }
}
