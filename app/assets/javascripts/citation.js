/* "Copia la citazione". La scheda può arrivare via pjax: l'evento sta su document. */
(function ($) {
  function select(node) {
    var range = document.createRange();
    range.selectNodeContents(node);
    var selection = window.getSelection();
    selection.removeAllRanges();
    selection.addRange(range);
  }

  $(document).on('click', '#citation-copy', function () {
    var text = document.getElementById('citation-text');
    var $status = $('#citation-status');
    function done() { $status.text('Citazione copiata.'); }
    // senza HTTPS o senza permesso: si seleziona il testo e si prova il vecchio comando
    function fallback() {
      select(text);
      if (document.execCommand && document.execCommand('copy')) { window.getSelection().removeAllRanges(); done(); } else { $status.text('Testo selezionato: copialo con Ctrl+C.'); }
    }
    $status.text('');
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText($(text).text()).then(done, fallback);
    } else {
      fallback();
    }
  });
})(jQuery);
