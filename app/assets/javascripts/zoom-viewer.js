/* Visualizzatore con zoom profondo (OpenSeadragon + IIIF), in una finestra <dialog>: il browser
   blocca il resto della pagina, chiude con Esc e riporta il focus sul pulsante.
   OpenSeadragon si scarica solo alla prima apertura. La scheda può arrivare via pjax: gli eventi
   stanno su document. */
(function ($) {
  var viewer = null;

  function loadScript(url) {
    if (window.OpenSeadragon) { return $.Deferred().resolve().promise(); }
    return $.ajax({ url: url, dataType: 'script', cache: true });
  }

  function setStatus(dialog, text) {
    $(dialog).find('.zoom-viewer-status').text(text);
  }

  function describe(dialog, images, page) {
    var text = 'Immagine ' + (page + 1) + ' di ' + images.length;
    if (images[page].title) { text += ': ' + images[page].title; }
    setStatus(dialog, text);
    $(viewer.canvas).attr('aria-label', text + '. Frecce per spostarsi, più e meno per lo zoom, zero per vederla intera.');
    $(dialog).find('[data-zoom-action=previous]').prop('disabled', page === 0);
    $(dialog).find('[data-zoom-action=next]').prop('disabled', page === images.length - 1);
  }

  function start(dialog) {
    var images = $(dialog).data('images');
    var replaced = {};
    var calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    viewer = OpenSeadragon({
      element: $(dialog).find('.zoom-viewer-image')[0],
      tileSources: $.map(images, function (image) { return image.iiif; }),
      sequenceMode: true,
      showNavigationControl: false,
      showSequenceControl: false,
      showNavigator: true,          // riquadro d'insieme: un clic sposta la vista, senza trascinare
      navigatorPosition: 'TOP_RIGHT',
      drawer: 'canvas',             // con WebGL i riquadri richiederebbero le intestazioni CORS
      maxZoomPixelRatio: 2,
      visibilityRatio: 0.5,
      animationTime: calm ? 0 : 0.8
    });
    $(viewer.canvas).attr('role', 'application');

    viewer.addHandler('page', function (event) { describe(dialog, images, event.page); });
    // Server IIIF non raggiungibile o immagine non leggibile: si usa la copia ridotta della galleria
    viewer.addHandler('open-failed', function () {
      var page = viewer.currentPage();
      if (replaced[page]) {
        setStatus(dialog, 'Immagine ' + (page + 1) + ' di ' + images.length + ': non è stato possibile caricarla.');
        return;
      }
      replaced[page] = true;
      viewer.tileSources[page] = { type: 'image', url: images[page].large };
      viewer.open(viewer.tileSources[page]);
    });
    describe(dialog, images, 0);
    viewer.canvas.focus();
  }

  function act(dialog, action) {
    if (action === 'close') { dialog.close(); return; }
    if (!viewer) { return; }
    switch (action) {
      case 'previous': viewer.goToPage(viewer.currentPage() - 1); break;
      case 'next':     viewer.goToPage(viewer.currentPage() + 1); break;
      case 'home':     viewer.viewport.goHome(); break;
      case 'in':
      case 'out':
        viewer.viewport.zoomBy(action === 'in' ? 1.6 : 1 / 1.6);
        viewer.viewport.applyConstraints();
        break;
    }
  }

  $(document).on('click', '#open-zoom-viewer', function () {
    var dialog = document.getElementById('zoom-viewer');
    dialog.showModal();
    if (!dialog.getAttribute('data-ready')) {
      dialog.setAttribute('data-ready', 'true');
      // l'evento "close" non risale fino a document
      dialog.addEventListener('close', function () {
        if (viewer) { viewer.destroy(); viewer = null; }
      });
    }
    setStatus(dialog, 'Caricamento...');
    loadScript($(dialog).data('script')).then(function () {
      if (dialog.open && !viewer) { start(dialog); }
    }, function () {
      setStatus(dialog, 'Non è stato possibile aprire il visualizzatore. Le immagini si vedono anche nella galleria.');
    });
  });

  $(document).on('click', '#zoom-viewer [data-zoom-action]', function () {
    act(document.getElementById('zoom-viewer'), $(this).data('zoom-action'));
  });
})(jQuery);
