/**
 * PaperWise - Mobile Sidebar Navigation
 * Handles hamburger menu, overlay, and close-on-link-click
 */

(function() {
  'use strict';
  
  // Initialize on DOM ready
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initMobileSidebar);
  } else {
    initMobileSidebar();
  }
  
  function initMobileSidebar() {
    const sidebar = document.querySelector('.sidebar');
    if (!sidebar) return;
    
    // Create overlay if it doesn't exist
    let overlay = document.querySelector('.sidebar-overlay');
    if (!overlay) {
      overlay = document.createElement('div');
      overlay.className = 'sidebar-overlay';
      document.body.appendChild(overlay);
    }
    
    // Toggle sidebar function
    window.toggleSidebar = function() {
      sidebar.classList.toggle('open');
      overlay.classList.toggle('active');
    };
    
    // Close sidebar when overlay is clicked
    overlay.addEventListener('click', function() {
      sidebar.classList.remove('open');
      overlay.classList.remove('active');
    });
    
    // Close sidebar when any navigation link is clicked
    const sidebarLinks = sidebar.querySelectorAll('a');
    sidebarLinks.forEach(function(link) {
      link.addEventListener('click', function() {
        // Small delay to allow navigation to start
        setTimeout(function() {
          sidebar.classList.remove('open');
          overlay.classList.remove('active');
        }, 100);
      });
    });
    
    // Close sidebar on escape key
    document.addEventListener('keydown', function(e) {
      if (e.key === 'Escape' && sidebar.classList.contains('open')) {
        sidebar.classList.remove('open');
        overlay.classList.remove('active');
      }
    });
  }
})();
