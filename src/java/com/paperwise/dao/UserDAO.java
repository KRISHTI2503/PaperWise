package com.paperwise.dao;

import com.paperwise.model.User;

import javax.naming.Context;
import javax.naming.InitialContext;
import javax.naming.NamingException;
import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.logging.Level;
import java.util.logging.Logger;

public class UserDAO {

    private static final Logger LOGGER = Logger.getLogger(UserDAO.class.getName());

    private static final String JNDI_DATASOURCE = "java:comp/env/jdbc/paperwise";

    private static final String SQL_FIND_BY_USERNAME =
            "SELECT user_id, username, email, password, role, created_at, firebase_uid, auth_provider " +
            "FROM users " +
            "WHERE username = ?";

    private static final String SQL_FIND_BY_ID =
            "SELECT user_id, username, email, password, role, created_at, firebase_uid, auth_provider " +
            "FROM users " +
            "WHERE user_id = ?";

    private static final String SQL_FIND_BY_EMAIL =
            "SELECT user_id, username, email, password, role, created_at, firebase_uid, auth_provider " +
            "FROM users " +
            "WHERE LOWER(email) = LOWER(?)";

    private static final String SQL_FIND_BY_FIREBASE_UID =
            "SELECT user_id, username, email, password, role, created_at, firebase_uid, auth_provider " +
            "FROM users " +
            "WHERE firebase_uid = ?";

    private static final String SQL_LINK_FIREBASE_ACCOUNT =
            "UPDATE users " +
            "SET firebase_uid = ?, auth_provider = 'google' " +
            "WHERE user_id = ?";

    private static final String SQL_INSERT_GOOGLE_USER =
            "INSERT INTO users (username, email, password, role, auth_provider, firebase_uid, created_at) " +
            "VALUES (?, ?, NULL, ?, 'google', ?, CURRENT_TIMESTAMP)";

    private static final String SQL_VALIDATE_LOGIN =
            "SELECT 1 " +
            "FROM users " +
            "WHERE username = ? AND password = ?";

    private static final String SQL_USERNAME_EXISTS =
            "SELECT 1 " +
            "FROM users " +
            "WHERE username = ?";

    private static final String SQL_INSERT_USER =
            "INSERT INTO users (username, email, password, role, created_at, firebase_uid, auth_provider) " +
            "VALUES (?, ?, ?, ?, CURRENT_TIMESTAMP, NULL, 'local')";

    private static final String SQL_COUNT_STUDENTS =
            "SELECT COUNT(*) FROM users WHERE role = 'student'";

    private static final String SQL_FIND_ALL_STUDENTS =
            "SELECT u.user_id, u.username, u.email, u.role, u.created_at, " +
            "       COALESCE((SELECT COUNT(*) FROM votes v " +
            "                 WHERE v.user_id = u.user_id), 0) AS useful_marks_given, " +
            "       COALESCE((SELECT COUNT(*) FROM paper_requests pr " +
            "                 WHERE pr.user_id = u.user_id), 0) AS requests_made " +
            "FROM users u " +
            "WHERE u.role = 'student' " +
            "ORDER BY u.created_at DESC";

    private static final String SQL_COUNT_ACTIVE_THIS_MONTH =
            "SELECT COUNT(DISTINCT u.user_id) " +
            "FROM users u " +
            "WHERE u.role = 'student' " +
            "  AND ( " +
            "    EXISTS (SELECT 1 FROM votes v " +
            "            WHERE v.user_id = u.user_id " +
            "              AND DATE_TRUNC('month', CURRENT_DATE) <= CURRENT_DATE) " +
            "    OR " +
            "    EXISTS (SELECT 1 FROM paper_requests pr " +
            "            WHERE pr.user_id = u.user_id " +
            "              AND DATE_TRUNC('month', pr.requested_at) = DATE_TRUNC('month', CURRENT_DATE)) " +
            "  )";

    private DataSource dataSource;

    private DataSource getDataSource() {
        if (dataSource == null) {
            try {
                Context initContext = new InitialContext();
                dataSource = (DataSource) initContext.lookup(JNDI_DATASOURCE);
            } catch (NamingException e) {
                LOGGER.log(Level.SEVERE,
                        "JNDI lookup failed for resource: " + JNDI_DATASOURCE, e);
                throw new DAOException(
                        "Unable to locate DataSource via JNDI. " +
                        "Verify that '" + JNDI_DATASOURCE + "' is declared in context.xml.", e);
            }
        }
        return dataSource;
    }

    public int getStudentCount() {
        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_COUNT_STUDENTS);
             ResultSet resultSet = statement.executeQuery()) {
            if (resultSet.next()) return resultSet.getInt(1);
        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE, "Database error while counting students.", e);
            throw new DAOException("Failed to count students.", e);
        }
        return 0;
    }

    /**
     * Returns all student-role users with their useful marks given and requests made counts.
     */
    public List<User> getAllStudents() {
        List<User> students = new ArrayList<>();

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_FIND_ALL_STUDENTS);
             ResultSet resultSet = statement.executeQuery()) {

            while (resultSet.next()) {
                User user = new User();
                user.setUserId(resultSet.getInt("user_id"));
                user.setUsername(resultSet.getString("username"));
                user.setEmail(resultSet.getString("email"));
                user.setRole(resultSet.getString("role"));

                java.sql.Timestamp createdAt = resultSet.getTimestamp("created_at");
                if (createdAt != null) {
                    user.setCreatedAt(createdAt.toLocalDateTime());
                }

                user.setUsefulMarksGiven(resultSet.getInt("useful_marks_given"));
                user.setRequestsMade(resultSet.getInt("requests_made"));
                students.add(user);
            }

            LOGGER.log(Level.INFO, "Retrieved {0} students.", students.size());

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE, "Database error while fetching all students.", e);
            throw new DAOException("Failed to retrieve students.", e);
        }

        return students;
    }

    /**
     * Returns count of students who have at least 1 vote OR 1 request in the current calendar month.
     */
    public int getActiveStudentsThisMonth() {
        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_COUNT_ACTIVE_THIS_MONTH);
             ResultSet resultSet = statement.executeQuery()) {
            if (resultSet.next()) return resultSet.getInt(1);
        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE, "Database error while counting active students this month.", e);
            throw new DAOException("Failed to count active students.", e);
        }
        return 0;
    }

    public User getUserByUsername(String username) {
        if (username == null || username.isBlank()) {
            throw new IllegalArgumentException("Username must not be null or blank.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_FIND_BY_USERNAME)) {

            statement.setString(1, username);

            try (ResultSet resultSet = statement.executeQuery()) {
                if (resultSet.next()) {
                    return mapRow(resultSet);
                }
            }

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error while fetching user by username: " + username, e);
            throw new DAOException("Failed to retrieve user by username.", e);
        }

        return null;
    }

    public User getUserById(int userId) {
        if (userId <= 0) {
            throw new IllegalArgumentException("userId must be a positive integer.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_FIND_BY_ID)) {

            statement.setInt(1, userId);

            try (ResultSet resultSet = statement.executeQuery()) {
                if (resultSet.next()) {
                    return mapRow(resultSet);
                }
            }

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error while fetching user by id: " + userId, e);
            throw new DAOException("Failed to retrieve user by id.", e);
        }

        return null;
    }

    public boolean validateLogin(String username, String password) {
        if (username == null || username.isBlank()) {
            throw new IllegalArgumentException("Username must not be null or blank.");
        }
        if (password == null || password.isEmpty()) {
            throw new IllegalArgumentException("Password must not be null or empty.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_FIND_BY_USERNAME)) {

            statement.setString(1, username);

            try (ResultSet resultSet = statement.executeQuery()) {
                if (!resultSet.next()) {
                    // User not found - return false without indicating why
                    return false;
                }

                String storedPassword = resultSet.getString("password");
                int userId = resultSet.getInt("user_id");

                // Verify password using PasswordUtil (handles both hashed and plain-text)
                boolean isValid = com.paperwise.util.PasswordUtil.verify(password, storedPassword);

                if (isValid && !com.paperwise.util.PasswordUtil.isHashed(storedPassword)) {
                    // Password matched but it's plain-text - upgrade to BCrypt hash
                    // This is the transitional migration: on successful login, re-hash the password
                    try {
                        String hashedPassword = com.paperwise.util.PasswordUtil.hash(password);
                        upgradePasswordHash(connection, userId, hashedPassword);
                        LOGGER.log(Level.INFO, "Password upgraded to BCrypt for user ID: {0}", userId);
                    } catch (Exception e) {
                        // Log the error but don't block the login
                        LOGGER.log(Level.WARNING, 
                                "Failed to upgrade password hash for user ID: " + userId, e);
                    }
                }

                return isValid;
            }

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error during login validation", e);
            throw new DAOException("Failed to validate login credentials.", e);
        }
    }

    /**
     * Upgrade a plain-text password to BCrypt hash.
     * Called during transitional migration when a user logs in with valid plain-text password.
     * 
     * @param connection Active database connection
     * @param userId User ID to update
     * @param hashedPassword BCrypt-hashed password
     * @throws SQLException if update fails
     */
    private void upgradePasswordHash(Connection connection, int userId, String hashedPassword) 
            throws SQLException {
        String sql = "UPDATE users SET password = ? WHERE user_id = ?";
        try (PreparedStatement statement = connection.prepareStatement(sql)) {
            statement.setString(1, hashedPassword);
            statement.setInt(2, userId);
            statement.executeUpdate();
        }
    }

    public boolean usernameExists(String username) {
        if (username == null || username.isBlank()) {
            throw new IllegalArgumentException("Username must not be null or blank.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_USERNAME_EXISTS)) {

            statement.setString(1, username);

            try (ResultSet resultSet = statement.executeQuery()) {
                return resultSet.next();
            }

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error while checking username existence: " + username, e);
            throw new DAOException("Failed to check username existence.", e);
        }
    }

    public boolean registerUser(User user) {
        if (user == null) {
            throw new IllegalArgumentException("User must not be null.");
        }
        if (user.getUsername() == null || user.getUsername().isBlank()) {
            throw new IllegalArgumentException("Username must not be null or blank.");
        }
        if (user.getEmail() == null || user.getEmail().isBlank()) {
            throw new IllegalArgumentException("Email must not be null or blank.");
        }
        if (user.getPassword() == null || user.getPassword().isEmpty()) {
            throw new IllegalArgumentException("Password must not be null or empty.");
        }

        String role = (user.getRole() == null || user.getRole().isBlank())
                      ? "student"
                      : user.getRole();

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_INSERT_USER)) {

            statement.setString(1, user.getUsername());
            statement.setString(2, user.getEmail());
            statement.setString(3, user.getPassword());
            statement.setString(4, role);

            int rowsAffected = statement.executeUpdate();

            if (rowsAffected > 0) {
                LOGGER.log(Level.INFO,
                        "User ''{0}'' registered successfully with role ''{1}''.",
                        new Object[]{user.getUsername(), role});
                return true;
            }

            return false;

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error during user registration for username: " + user.getUsername(), e);
            throw new DAOException("Failed to register user.", e);
        }
    }

    private User mapRow(ResultSet resultSet) throws SQLException {
        User user = new User();
        user.setUserId(resultSet.getInt("user_id"));
        user.setUsername(resultSet.getString("username"));
        user.setEmail(resultSet.getString("email"));
        user.setPassword(resultSet.getString("password"));
        user.setRole(resultSet.getString("role"));

        java.sql.Timestamp createdAt = resultSet.getTimestamp("created_at");
        if (createdAt != null) {
            user.setCreatedAt(createdAt.toLocalDateTime());
        }

        // Set Firebase-related fields (may be null for local accounts)
        user.setFirebaseUid(resultSet.getString("firebase_uid"));
        user.setAuthProvider(resultSet.getString("auth_provider"));

        return user;
    }

    public static class DAOException extends RuntimeException {

        public DAOException(String message) {
            super(message);
        }

        public DAOException(String message, Throwable cause) {
            super(message, cause);
        }
    }

    /**
     * Find user by email address (case-insensitive)
     * 
     * @param email Email address to search for
     * @return User object if found, null otherwise
     * @throws DAOException if database error occurs
     */
    public User getUserByEmail(String email) {
        if (email == null || email.isBlank()) {
            throw new IllegalArgumentException("Email must not be null or blank.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_FIND_BY_EMAIL)) {

            statement.setString(1, email);

            try (ResultSet resultSet = statement.executeQuery()) {
                if (resultSet.next()) {
                    return mapRow(resultSet);
                }
            }

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error while fetching user by email: " + email, e);
            throw new DAOException("Failed to retrieve user by email.", e);
        }

        return null;
    }

    /**
     * Find user by Firebase UID
     * 
     * @param firebaseUid Firebase UID to search for
     * @return User object if found, null otherwise
     * @throws DAOException if database error occurs
     */
    public User getUserByFirebaseUid(String firebaseUid) {
        if (firebaseUid == null || firebaseUid.isBlank()) {
            throw new IllegalArgumentException("Firebase UID must not be null or blank.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_FIND_BY_FIREBASE_UID)) {

            statement.setString(1, firebaseUid);

            try (ResultSet resultSet = statement.executeQuery()) {
                if (resultSet.next()) {
                    return mapRow(resultSet);
                }
            }

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error while fetching user by Firebase UID: " + firebaseUid, e);
            throw new DAOException("Failed to retrieve user by Firebase UID.", e);
        }

        return null;
    }

    /**
     * Link Firebase UID to existing PaperWise user account
     * 
     * This is used when a user who registered with email/password
     * later signs in with Google using the same email address.
     * 
     * @param userId PaperWise user ID
     * @param firebaseUid Firebase UID to link
     * @return true if linking successful, false otherwise
     * @throws DAOException if database error occurs
     */
    public boolean linkFirebaseAccount(int userId, String firebaseUid) {
        if (userId <= 0) {
            throw new IllegalArgumentException("User ID must be a positive integer.");
        }
        if (firebaseUid == null || firebaseUid.isBlank()) {
            throw new IllegalArgumentException("Firebase UID must not be null or blank.");
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_LINK_FIREBASE_ACCOUNT)) {

            statement.setString(1, firebaseUid);
            statement.setInt(2, userId);

            int rowsAffected = statement.executeUpdate();

            if (rowsAffected > 0) {
                LOGGER.log(Level.INFO,
                        "Successfully linked Firebase UID to user ID: {0}", userId);
                return true;
            }

            return false;

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error while linking Firebase account for user ID: " + userId, e);
            throw new DAOException("Failed to link Firebase account.", e);
        }
    }

    /**
     * Register a new user via Google Sign-In
     * 
     * Creates a new PaperWise user account with:
     * - No password (authentication via Firebase)
     * - auth_provider = 'google'
     * - Firebase UID stored for future lookups
     * - Default 'student' role
     * 
     * @param user User object with username, email, role
     * @param firebaseUid Firebase UID from Google Sign-In
     * @return true if registration successful, false otherwise
     * @throws DAOException if database error occurs
     */
    public boolean registerGoogleUser(User user, String firebaseUid) {
        if (user == null) {
            throw new IllegalArgumentException("User must not be null.");
        }
        if (user.getUsername() == null || user.getUsername().isBlank()) {
            throw new IllegalArgumentException("Username must not be null or blank.");
        }
        if (user.getEmail() == null || user.getEmail().isBlank()) {
            throw new IllegalArgumentException("Email must not be null or blank.");
        }
        if (firebaseUid == null || firebaseUid.isBlank()) {
            throw new IllegalArgumentException("Firebase UID must not be null or blank.");
        }

        String role = (user.getRole() == null || user.getRole().isBlank())
                      ? "student"
                      : user.getRole();

        // SECURITY: Never allow 'admin' role from Google Sign-In
        if ("admin".equalsIgnoreCase(role)) {
            LOGGER.log(Level.WARNING,
                    "Attempted to create Google user with admin role. Forcing 'student' role.");
            role = "student";
        }

        try (Connection connection = getDataSource().getConnection();
             PreparedStatement statement = connection.prepareStatement(SQL_INSERT_GOOGLE_USER)) {

            statement.setString(1, user.getUsername());
            statement.setString(2, user.getEmail());
            statement.setString(3, role);
            statement.setString(4, firebaseUid);

            int rowsAffected = statement.executeUpdate();

            if (rowsAffected > 0) {
                LOGGER.log(Level.INFO,
                        "Google user ''{0}'' registered successfully with role ''{1}'' and Firebase UID.",
                        new Object[]{user.getUsername(), role});
                return true;
            }

            return false;

        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE,
                    "Database error during Google user registration for username: " + user.getUsername(), e);
            throw new DAOException("Failed to register Google user.", e);
        }
    }
}