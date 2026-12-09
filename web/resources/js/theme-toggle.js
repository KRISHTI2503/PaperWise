/**
 * PaperWise Theme Toggle
 * Handles dark/light theme switching with localStorage persistence
 * No white flash on page load
 */

(function() {
    'use strict';
    
    const STORAGE_KEY = 'paperwise-theme';
    const THEME_ATTR = 'data-theme';
    
    /**
     * Get saved theme from localStorage or system preference
     */
    function getSavedTheme() {
        const saved = localStorage.getItem(STORAGE_KEY);
        if (saved === 'light' || saved === 'dark') {
            return saved;
        }
        // Respect system preference if nothing saved
        if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) {
            return 'dark';
        }
        return 'light';
    }
    
    /**
     * Apply theme to document
     */
    function applyTheme(theme) {
        document.documentElement.setAttribute(THEME_ATTR, theme);
        localStorage.setItem(STORAGE_KEY, theme);
    }
    
    /**
     * Toggle between light and dark
     */
    function toggleTheme() {
        const currentTheme = document.documentElement.getAttribute(THEME_ATTR) || 'light';
        const newTheme = currentTheme === 'light' ? 'dark' : 'light';
        applyTheme(newTheme);
    }
    
    /**
     * Initialize theme toggle button
     */
    function initThemeToggle() {
        const toggleBtn = document.getElementById('theme-toggle-btn');
        if (toggleBtn) {
            toggleBtn.addEventListener('click', toggleTheme);
        }
    }
    
    // Apply saved theme immediately (before page renders)
    applyTheme(getSavedTheme());
    
    // Initialize toggle button when DOM is ready
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', initThemeToggle);
    } else {
        initThemeToggle();
    }
    
    // Export for manual use if needed
    window.PaperWiseTheme = {
        toggle: toggleTheme,
        set: applyTheme,
        get: getSavedTheme
    };
})();
