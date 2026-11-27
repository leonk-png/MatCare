/**
 * MatCare Cookie & Tracking Consent Banner
 * Compliant with GDPR, ePrivacy Directive, and Kenya Data Protection Act.
 */
(function() {
  const STORAGE_KEY = 'matcare_cookie_consent';

  function getConsent() {
    try {
      const stored = localStorage.getItem(STORAGE_KEY);
      return stored ? JSON.parse(stored) : null;
    } catch (e) {
      return null;
    }
  }

  function saveConsent(consent) {
    try {
      consent.timestamp = new Date().toISOString();
      localStorage.setItem(STORAGE_KEY, JSON.stringify(consent));
      window.dispatchEvent(new CustomEvent('matcare_consent_updated', { detail: consent }));
    } catch (e) {
      console.warn('Unable to persist MatCare cookie consent', e);
    }
  }

  window.MatCareConsent = {
    getConsent: getConsent,
    hasAnalyticsConsent: function() {
      const c = getConsent();
      return c ? !!c.analytics : false;
    },
    hasFunctionalConsent: function() {
      const c = getConsent();
      return c ? !!c.functional : false;
    },
    openPreferences: function() {
      showModal();
    }
  };

  // Add styles
  const styles = `
    #matcare-cookie-banner {
      position: fixed;
      bottom: 1.5rem;
      left: 50%;
      transform: translateX(-50%);
      width: calc(100% - 2rem);
      max-width: 760px;
      background: #1e293b;
      color: #f8fafc;
      border: 1px solid #334155;
      border-radius: 14px;
      padding: 1.25rem 1.5rem;
      box-shadow: 0 20px 25px -5px rgba(0, 0, 0, 0.5), 0 8px 10px -6px rgba(0, 0, 0, 0.5);
      z-index: 999999;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      font-size: 0.95rem;
      line-height: 1.5;
      animation: matcare-slide-up 0.3s cubic-bezier(0.16, 1, 0.3, 1);
    }
    @keyframes matcare-slide-up {
      from { transform: translate(-50%, 40px); opacity: 0; }
      to { transform: translate(-50%, 0); opacity: 1; }
    }
    .matcare-banner-content {
      display: flex;
      flex-direction: column;
      gap: 1rem;
    }
    .matcare-banner-header {
      display: flex;
      align-items: center;
      gap: 0.5rem;
      font-weight: 600;
      font-size: 1.05rem;
      color: #fff;
    }
    .matcare-banner-header svg {
      width: 22px;
      height: 22px;
      fill: #10b981;
    }
    .matcare-banner-text {
      color: #cbd5e1;
      font-size: 0.9rem;
    }
    .matcare-banner-text a {
      color: #38bdf8;
      text-decoration: underline;
    }
    .matcare-banner-buttons {
      display: flex;
      flex-wrap: wrap;
      gap: 0.75rem;
      justify-content: flex-end;
    }
    .matcare-btn {
      padding: 0.55rem 1.1rem;
      border-radius: 8px;
      font-size: 0.88rem;
      font-weight: 600;
      cursor: pointer;
      border: none;
      transition: all 0.2s;
    }
    .matcare-btn-primary {
      background: #10b981;
      color: #042f2e;
    }
    .matcare-btn-primary:hover { background: #059669; }
    .matcare-btn-secondary {
      background: #334155;
      color: #f8fafc;
    }
    .matcare-btn-secondary:hover { background: #475569; }
    .matcare-btn-outline {
      background: transparent;
      color: #94a3b8;
      border: 1px solid #475569;
    }
    .matcare-btn-outline:hover {
      color: #fff;
      border-color: #94a3b8;
    }

    /* Modal Overlay */
    #matcare-consent-modal-overlay {
      position: fixed;
      top: 0; left: 0; right: 0; bottom: 0;
      background: rgba(0,0,0,0.7);
      backdrop-filter: blur(4px);
      display: flex;
      align-items: center;
      justify-content: center;
      z-index: 1000000;
      padding: 1rem;
      animation: matcare-fade-in 0.2s ease;
    }
    @keyframes matcare-fade-in {
      from { opacity: 0; }
      to { opacity: 1; }
    }
    #matcare-consent-modal {
      background: #1e293b;
      border: 1px solid #334155;
      border-radius: 16px;
      max-width: 580px;
      width: 100%;
      color: #f8fafc;
      padding: 1.75rem;
      max-height: 90vh;
      overflow-y: auto;
      box-shadow: 0 25px 50px -12px rgba(0,0,0,0.7);
    }
    .matcare-modal-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 1.25rem;
      padding-bottom: 0.75rem;
      border-bottom: 1px solid #334155;
    }
    .matcare-modal-header h3 {
      font-size: 1.25rem;
      margin: 0;
      color: #fff;
    }
    .matcare-modal-close {
      background: none;
      border: none;
      color: #94a3b8;
      font-size: 1.5rem;
      cursor: pointer;
    }
    .matcare-category-card {
      background: #0f172a;
      border: 1px solid #334155;
      border-radius: 10px;
      padding: 1rem;
      margin-bottom: 1rem;
    }
    .matcare-category-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 0.4rem;
    }
    .matcare-category-title {
      font-weight: 600;
      font-size: 0.95rem;
      color: #fff;
    }
    .matcare-category-badge {
      font-size: 0.75rem;
      background: #047857;
      color: #a7f3d0;
      padding: 0.2rem 0.5rem;
      border-radius: 4px;
      font-weight: 500;
    }
    .matcare-category-desc {
      font-size: 0.85rem;
      color: #94a3b8;
      margin: 0;
    }
    .matcare-switch {
      position: relative;
      display: inline-block;
      width: 44px;
      height: 24px;
    }
    .matcare-switch input { opacity: 0; width: 0; height: 0; }
    .matcare-slider {
      position: absolute;
      cursor: pointer;
      top: 0; left: 0; right: 0; bottom: 0;
      background-color: #475569;
      transition: .2s;
      border-radius: 24px;
    }
    .matcare-slider:before {
      position: absolute;
      content: "";
      height: 18px;
      width: 18px;
      left: 3px;
      bottom: 3px;
      background-color: white;
      transition: .2s;
      border-radius: 50%;
    }
    input:checked + .matcare-slider {
      background-color: #10b981;
    }
    input:checked + .matcare-slider:before {
      transform: translateX(20px);
    }
    input:disabled + .matcare-slider {
      opacity: 0.6;
      cursor: not-allowed;
    }
    .matcare-modal-footer {
      display: flex;
      justify-content: flex-end;
      gap: 0.75rem;
      margin-top: 1.5rem;
      padding-top: 1rem;
      border-top: 1px solid #334155;
    }
  `;

  function injectStyles() {
    if (document.getElementById('matcare-cookie-styles')) return;
    const styleEl = document.createElement('style');
    styleEl.id = 'matcare-cookie-styles';
    styleEl.textContent = styles;
    document.head.appendChild(styleEl);
  }

  function showBanner() {
    if (document.getElementById('matcare-cookie-banner')) return;
    injectStyles();

    const banner = document.createElement('div');
    banner.id = 'matcare-cookie-banner';
    banner.innerHTML = `
      <div class="matcare-banner-content">
        <div class="matcare-banner-header">
          <svg viewBox="0 0 24 24"><path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-1 17.93c-3.95-.49-7-3.85-7-7.93 0-.62.08-1.21.21-1.79L9 15v1c0 1.1.9 2 2 2v1.93zm6.9-2.54c-.26-.81-1-1.39-1.9-1.39h-1v-3c0-.55-.45-1-1-1H8v-2h2c.55 0 1-.45 1-1V7h2c1.1 0 2-.9 2-2v-.41c2.93 1.19 5 4.06 5 7.41 0 2.08-.8 3.97-2.1 5.39z"/></svg>
          <span>Privacy & Cookie Preferences</span>
        </div>
        <div class="matcare-banner-text">
          MatCare uses strictly necessary local storage to protect your maternal health records and preferences with hardware encryption. With your permission, we also use privacy-preserving analytics to improve app stability. We never sell your data or track you across external sites.
          See our <a href="cookie-policy.html">Cookie Policy</a> and <a href="privacy-policy.html">Privacy Policy</a>.
        </div>
        <div class="matcare-banner-buttons">
          <button class="matcare-btn matcare-btn-outline" id="matcare-btn-customize">Customize</button>
          <button class="matcare-btn matcare-btn-secondary" id="matcare-btn-reject">Reject Non-Essential</button>
          <button class="matcare-btn matcare-btn-primary" id="matcare-btn-accept">Accept All</button>
        </div>
      </div>
    `;

    document.body.appendChild(banner);

    document.getElementById('matcare-btn-accept').addEventListener('click', function() {
      saveConsent({ necessary: true, functional: true, analytics: true });
      banner.remove();
    });

    document.getElementById('matcare-btn-reject').addEventListener('click', function() {
      saveConsent({ necessary: true, functional: false, analytics: false });
      banner.remove();
    });

    document.getElementById('matcare-btn-customize').addEventListener('click', function() {
      banner.remove();
      showModal();
    });
  }

  function showModal() {
    if (document.getElementById('matcare-consent-modal-overlay')) return;
    injectStyles();

    const current = getConsent() || { necessary: true, functional: true, analytics: false };

    const overlay = document.createElement('div');
    overlay.id = 'matcare-consent-modal-overlay';
    overlay.innerHTML = `
      <div id="matcare-consent-modal" role="dialog" aria-modal="true" aria-labelledby="matcare-modal-title">
        <div class="matcare-modal-header">
          <h3 id="matcare-modal-title">Cookie & Tracking Settings</h3>
          <button class="matcare-modal-close" id="matcare-modal-close-btn">&times;</button>
        </div>

        <p style="font-size:0.9rem; color:#cbd5e1; margin-bottom:1.25rem;">
          Customize which technologies MatCare is permitted to use on your browser. Your encrypted health records are always stored locally and never transmitted.
        </p>

        <!-- Tier 1: Necessary -->
        <div class="matcare-category-card">
          <div class="matcare-category-header">
            <span class="matcare-category-title">1. Strictly Necessary Storage</span>
            <span class="matcare-category-badge">Always Active</span>
          </div>
          <p class="matcare-category-desc">
            Required for on-device hardware encryption keys, session security, and language selection.
          </p>
        </div>

        <!-- Tier 2: Functional -->
        <div class="matcare-category-card">
          <div class="matcare-category-header">
            <span class="matcare-category-title">2. Functional & Map Cache</span>
            <label class="matcare-switch">
              <input type="checkbox" id="matcare-modal-functional" ${current.functional !== false ? 'checked' : ''}>
              <span class="matcare-slider"></span>
            </label>
          </div>
          <p class="matcare-category-desc">
            Remembers UI settings and caches vector map tiles to minimize mobile data usage during care searches.
          </p>
        </div>

        <!-- Tier 3: Analytics -->
        <div class="matcare-category-card">
          <div class="matcare-category-header">
            <span class="matcare-category-title">3. Analytics & Diagnostics</span>
            <label class="matcare-switch">
              <input type="checkbox" id="matcare-modal-analytics" ${current.analytics ? 'checked' : ''}>
              <span class="matcare-slider"></span>
            </label>
          </div>
          <p class="matcare-category-desc">
            Anonymized performance diagnostics and error telemetry to help us resolve crashes.
          </p>
        </div>

        <div class="matcare-modal-footer">
          <button class="matcare-btn matcare-btn-secondary" id="matcare-modal-reject-all">Reject Non-Essential</button>
          <button class="matcare-btn matcare-btn-primary" id="matcare-modal-save">Save Preferences</button>
        </div>
      </div>
    `;

    document.body.appendChild(overlay);

    function closeModal() {
      overlay.remove();
    }

    document.getElementById('matcare-modal-close-btn').addEventListener('click', closeModal);
    overlay.addEventListener('click', function(e) {
      if (e.target === overlay) closeModal();
    });

    document.getElementById('matcare-modal-reject-all').addEventListener('click', function() {
      saveConsent({ necessary: true, functional: false, analytics: false });
      closeModal();
    });

    document.getElementById('matcare-modal-save').addEventListener('click', function() {
      const funcChecked = document.getElementById('matcare-modal-functional').checked;
      const analyticsChecked = document.getElementById('matcare-modal-analytics').checked;
      saveConsent({
        necessary: true,
        functional: funcChecked,
        analytics: analyticsChecked
      });
      closeModal();
    });
  }

  // Auto-init on DOMContentLoaded or immediate
  function init() {
    // Respect Do Not Track / Global Privacy Control
    const dnt = navigator.doNotTrack === '1' || window.doNotTrack === '1' || navigator.globalPrivacyControl === true;
    const existing = getConsent();

    if (!existing) {
      if (dnt) {
        // Automatically default non-essential to false if DNT signal is present
        saveConsent({ necessary: true, functional: false, analytics: false });
      } else {
        showBanner();
      }
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
