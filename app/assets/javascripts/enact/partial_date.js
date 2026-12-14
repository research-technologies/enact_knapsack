/*
 * The calendar button beside a partial date (hyrax/compounds/_partial_date_field). It opens the
 * browser's own date picker, on an invisible date input with no name, so never submitted, lying
 * behind the text box. Picking a day fills the text box, which is what the form saves.
 */
(function () {
  if (window.enactPartialDateReady) return;
  window.enactPartialDateReady = true;

  // What the text box holds, as { date: 'YYYY-MM-DD', partial: } with a year or month taken as
  // its first day, or null if it can't be read. Enact::PartialDate does the real parsing.
  function read(text) {
    var parts = /^\d{4}(-\d{2}){0,2}$/.test(text) ? text.split('-')
      : /^(\d{1,2}[\/-]){0,2}\d{4}$/.test(text) ? text.split(/[\/-]/).reverse()
      : null;
    if (!parts) return null;
    var pad = function (part) { return (part || '1').padStart(2, '0'); };
    return { date: [parts[0], pad(parts[1]), pad(parts[2])].join('-'), partial: parts.length < 3 };
  }

  // Delegated from document, so these cover rows added later and survive Turbolinks visits.
  document.addEventListener('click', function (e) {
    var button = e.target.closest('[data-enact-partial-date-open]');
    if (!button) return;

    var field = button.closest('[data-enact-partial-date]');
    var text = field.querySelector('[data-enact-partial-date-text]');
    var picker = field.querySelector('[data-enact-partial-date-picker]');
    var known = read(text.value.trim());
    picker.value = known ? known.date : '';
    picker.dataset.openedValue = picker.value;
    picker.dataset.openedText = text.value;
    delete picker.dataset.moved;
    if (!picker.showPicker) return text.focus();
    picker.showPicker();
    // Open at a year or month's first day, but don't hold it, or picking that day would change
    // nothing and so go unnoticed.
    if (known && known.partial) picker.value = '';
  });

  document.addEventListener('input', function (e) {
    var picker = e.target;
    if (!picker.matches('[data-enact-partial-date-picker]')) return;

    var text = picker.closest('[data-enact-partial-date]').querySelector('[data-enact-partial-date-text]');
    // Going back to the opening day after moving off it is what Escape does, so put the text
    // back as it was. Going straight to it is picking it.
    text.value = picker.dataset.moved && picker.value === picker.dataset.openedValue
      ? picker.dataset.openedText
      : picker.value.split('-').reverse().join('/');
    picker.dataset.moved = 'true';
    text.dispatchEvent(new Event('change', { bubbles: true }));
  });
})();
