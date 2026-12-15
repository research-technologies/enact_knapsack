// Shows or hides compound sub-fields that depend on a sibling in the same row, such as a
// relationship's "Other" wording, which only applies once the type is "Other". The rules are
// in Enact::CompoundFieldConditions; _compound_row renders each such field with
// data-enact-shown-when-field / -value and its starting state.
//
// A field that already has something typed in stays visible, so nothing is hidden that would
// still be saved.
(function () {
  'use strict';

  function sync(row) {
    row.querySelectorAll('[data-enact-shown-when-field]').forEach(function (group) {
      var sibling = row.querySelector('[name$="[' + group.dataset.enactShownWhenField + ']"]');
      var input = group.querySelector('input:not([type=hidden]), textarea, select');
      var matches = sibling && sibling.value === group.dataset.enactShownWhenValue;
      group.hidden = !(matches || (input && input.value.trim() !== ''));
    });
  }

  // jQuery, not addEventListener: select2 v3 announces a choice by triggering jQuery's change.
  // Bound once the page has loaded, as this file can load before jQuery does. Delegated, so
  // rows added later are covered.
  document.addEventListener('DOMContentLoaded', function () {
    window.jQuery(document).on('change', '[data-hyrax-compound-row] select', function () {
      sync(this.closest('[data-hyrax-compound-row]'));
    });
  });
})();
