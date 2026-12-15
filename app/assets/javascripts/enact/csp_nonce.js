// Keeps inline scripts working under the Content-Security-Policy after the first page load. The
// browser holds on to that page's policy through Turbolinks visits and AJAX updates, so the server
// has to reuse its nonce. See HykuKnapsack::ContentSecurityPolicy.
(function () {
  'use strict';

  var nonce = document.currentScript && document.currentScript.nonce;
  if (!nonce || window.enactCspNonce) return;
  window.enactCspNonce = true;

  document.addEventListener('turbolinks:request-start', function (event) {
    event.data.xhr.setRequestHeader('X-CSP-Nonce', nonce);
  });

  // Turbolinks' saved pages (the Back button) lose the nonce attribute, which browsers hide once a
  // script is on the page. Only restored where the script's own nonce is the page's, so a script
  // that never had one gains nothing.
  document.addEventListener('turbolinks:before-render', function (event) {
    event.data.newBody.querySelectorAll('script').forEach(function (script) {
      if (script.nonce === nonce) script.setAttribute('nonce', nonce);
    });
  });

  // This can load before jQuery does.
  document.addEventListener('DOMContentLoaded', function () {
    if (!window.jQuery) return;
    window.jQuery(document).ajaxSend(function (_event, xhr, settings) {
      if (!settings.crossDomain) xhr.setRequestHeader('X-CSP-Nonce', nonce);
    });
  });
})();
