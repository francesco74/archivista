$(document).ready(function() {
  // RAILS_ENV=production rake assets:precompile per ricompilare

  $.jstree._themes = '/assets/jsTree/themes/';

  // Albero a fianco del contenuto solo su schermi larghi (breakpoint lg di Bootstrap Italia);
  // sotto, l'albero è un pannello richiudibile sopra il contenuto.
  var wideScreen = window.matchMedia('(min-width: 992px)');

  // La larghezza dell'albero la decide il CSS (flex); jQuery UI resizable imposta anche
  // l'altezza, che va tolta
  // L'altezza è quella visibile: in cima alla pagina l'albero comincia sotto la testata e, alto
  // quanto la finestra, avrebbe gli ultimi rami fuori dallo schermo.
  function reprocessWidths() {
    var wrapper = document.getElementById('fonds-tree-wrapper');
    if (!wrapper) {
      return;
    }
    wrapper.style.height = '';
    if (wideScreen.matches) {
      wrapper.style.height = Math.max(240, window.innerHeight - Math.max(0, wrapper.getBoundingClientRect().top)) + 'px';
    }
  }
  $(window).on('scroll resize', reprocessWidths);

  // "Dove sono": il ramo scelto e i livelli che lo contengono sono evidenziati (provincia.css);
  // center: porta il ramo in vista dentro l'albero, senza muovere la pagina
  function markCurrentNode(center) {
    var $tree = $('#fonds-tree');
    var $link = $tree.find('a.jstree-clicked').first();
    $tree.find('a[aria-current]').removeAttr('aria-current');
    $tree.find('li.tree-path').removeClass('tree-path');
    if (!$link.length) {
      return;
    }
    $link.attr('aria-current', 'true').parent('li').parentsUntil('#fonds-tree', 'li').addClass('tree-path');
    if (center) {
      var box = $tree[0].getBoundingClientRect();
      var row = $link[0].getBoundingClientRect();
      $tree[0].scrollTop += row.top - box.top - (box.height - row.height) / 2;
    }
  }

  // Su schermi stretti, dopo la scelta di un nodo o di un'unità: si chiude il pannello
  // dell'albero e si porta in vista il contenuto caricato
  function revealOnSmallScreens(selector) {
    if (wideScreen.matches) {
      return;
    }
    var tree = document.getElementById('fonds-tree-wrapper');
    if (tree && window.bootstrap && tree.classList.contains('show')) {
      bootstrap.Collapse.getOrCreateInstance(tree, { toggle: false }).hide();
    }
    var target = document.querySelector(selector);
    if (target) {
      target.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  }

  function cleanClassInfo() {
    $('tr.info').each(function() {
      $(this).removeClass('info');
    });
  }

  function disable_units_link(units) {
    if (units === 0) {
      $("#tab-units").parent().addClass('disabled');
      $("#tab-units").attr('href', '#');
    } else {
      $("#tab-units").parent().removeClass('disabled');
    }
  }

/*
  var suffix = (location.pathname.split("/").length > 3) ? 'units' : 'fond',
  initial_node_id = location.pathname.split("/").slice(2, 3).pop(),
  initial_unit_id = location.pathname.split("/").slice(4, 5).pop(),
  tree_width = parseInt(localStorage.getItem('tree_width')) || 280;

  nella versione 2.0.0 location.pathname possono essere:
  XXXXX/fonds/NN
  XXXXX/fonds/NN/units/UU
  XXXXX/groups/GG/fonds/NN
  XXXXX/groups/GG/fonds/NN/units/UU
  quindi si deve cambiare il modo con cui ricavare suffix, initial_node_id e initial_unit_id
*/
  var parts;
  var suffix;
  var group_context_path;
  var i;
  var group_id;
  var initial_node_id;
  var initial_unit_id;
  
  suffix = "fond";
  group_context_path = "";
  group_id = "";
  initial_node_id = 0;
  initial_unit_id = 0;

  parts = location.pathname.split("/");
  for (i = 0; i < parts.length; i++)
  {
    switch (parts[i])
    {
      case "groups":
        if (i < parts.length - 1) group_id = parts[i+1];
        break;
      case "fonds":
        if (i < parts.length - 1) initial_node_id = parts[i+1];
        break;
      case "units":
        if (i < parts.length - 1) initial_unit_id = parts[i+1];
        suffix = "units";
        break;
    }
  }
	if (group_id != "") group_context_path = "/groups/" + group_id;
  var tree_width = parseInt(localStorage.getItem('tree_width')) || 280;

  $('#fonds-tree-wrapper').css('width', tree_width);
  reprocessWidths();

  $("#fonds-tree").jstree({
    core: {
      initially_open: ["node-" + initial_node_id],
      strings: {
        loading: "Caricamento..."
      }
    },
    plugins: ["themes", "ui", "json_data"],
    themes: {
      theme: "apple",
      dots: false,
      icons: true
    },
    ui: {
      initially_select: ["#node-" + initial_node_id],
      "select_limit": 1
    },
    json_data: {
      ajax: {
        dataType: "json",
//        url: "/fonds/" + initial_node_id + "/tree.json"
        url: group_context_path + "/fonds/" + initial_node_id + "/tree.json"
      }
    }
  }).bind("select_node.jstree", function() {
    markCurrentNode(false);
  }).bind("loaded.jstree", function() {
    $(this).jstree('open_all');

    var isIE;
    isIE = BrowserDetectIsIE();
    $(this).find('a.changeable').each(function() {
      $(this).addClass('load-' + suffix);
      if (suffix === 'units') {
        $(this).attr("href", $(this).attr("href") + '/' + suffix);
      }

      var units_count = $(this).parent("li").data('units');
      if (units_count !== 0) {
        // il numero di unità; la spiegazione è nel suggerimento e per i lettori di schermo
        $(this).append(' <em title="Unità di primo livello">(' + units_count + '<span class="visually-hidden"> unità di primo livello</span>)</em>');
      }
      
      if (isIE) $(this).on("click", function() { window.location.href = $(this).attr("href"); return false; } );
    });

    var units;
    units = $("#node-" + initial_node_id).data('units');
    //disable_units_link(units);

    // il ramo iniziale è selezionato subito dopo il caricamento
    setTimeout(function() { reprocessWidths(); markCurrentNode(true); }, 0);
  });

  // Sul telefono l'albero è chiuso: il ramo si porta in vista quando si apre
  // (evento di Bootstrap: con jQuery il punto nel nome indicherebbe un'altra cosa)
  var treePanel = document.getElementById('fonds-tree-wrapper');
  if (treePanel) {
    treePanel.addEventListener('shown.bs.collapse', function() { markCurrentNode(true); });
  }

  /* Scroll to selected unit on page load */
  if (suffix === 'units' && initial_unit_id) {
    $("#units-tree-wrapper").scrollTo($("#unit-" + initial_unit_id).parents('tr'), 800, {
      axis: 'y'
    });
  }

  /* Highlight current unit and scroll to it */
  $("#units-tree").on("click", ".load-unit", function() {
    cleanClassInfo();
    $(this).parents('tr').addClass('info');
    $("#units-tree-wrapper").scrollTo($(this).parents('tr'), 800, {
      axis: 'y'
    });
  });

  /* Clic sui nodi dell'albero: jsTree annulla il clic (preventDefault) e
     pjax dalla 0.5 ignora i clic annullati, quindi le associazioni
     $(document).pjax('a.load-fond' ...) di master.js non bastano più. */
  $("#fonds-tree").on("click", "a.load-fond, a.load-units", function(event) {
    if (event.which > 1) {
      return;
    }
    if (event.metaKey || event.ctrlKey || event.shiftKey) {
      // anche l'apertura in una nuova scheda è bloccata da jsTree
      window.open(this.href, '_blank', 'noopener');
      return;
    }
    $.pjax({
      url: this.href,
      container: $(this).hasClass('load-units') ? '#units-tree' : '#fonds-wrapper'
    });
    revealOnSmallScreens('#main');
  });

  $("#units-tree").on("click", ".load-unit", function() {
    revealOnSmallScreens('#main-unit');
  });

  /* Update tabs links */
  $("#fonds-tree").on("click", ".load-fond", function() {
    href = $(this).attr('href');
    $('#tab-fonds').attr('href', href);
    $('#tab-units').attr('href', href + '/units');
  });

  $("#fonds-tree").on("click", ".load-units", function() {
    href = $(this).attr('href');
    tokens = href.split("/");
    tokens.pop();
    $('#tab-fonds').attr('href', tokens.join('/'));
    $('#tab-units').attr('href', href);
  });


  // /* Disable tab-units if there is nothing */
  // $("#fonds-tree").on("click", ".changeable", function() {
  //   units = $(this).parent().data('units');
  //   disable_units_link(units);
  // });

  /* Load description of the first unit in the list */
// sembra sia inutile
/*
  $('#units-tree').on('pjax:end', function() {
    $that = $('#units-tree').find('a.load-unit').first();
    if ($that.length !== 0) {
      $.pjax({
        // url: '/fonds/' + $that.data('fond-id') + '/units/' + $that.data('id'),
        url: group_context_path + '/fonds/' + $that.data('fond-id') + '/units/' + $that.data('id'),
        container: '#units-wrapper'
      });
      $("#units-tree-wrapper").scrollTo($("#unit-" + $that.data('id')).parents('tr'), 800, {
        axis: 'y'
      });
    } else {
      $("#units-wrapper").html('');
    }
  });

  /* Remember tree size */
  if (wideScreen.matches) $("#fonds-tree-wrapper").resizable({
    // jQuery UI 1.13 cerca le maniglie date come selettore solo tra i figli
    // diretti; #handle è più in basso, quindi si passa l'elemento
    handles: {
      'e': $("#handle")
    },
    minWidth: 180,
    maxWidth: 760,
    resize: function() {
      reprocessWidths();
    },
    stop: function(event, ui) {
      localStorage.setItem('tree_width', ui.size.width);
    }
  });

  /* Re-select the tree node when pressing back button */
  /* TODO: fatto parzialmente. C'è da fixare back su units */
  $(window).on('pjax:popstate', function(event) {
    // Debug
    // console.log(event.state);
    // anche con il gruppo nell'indirizzo: /groups/GG/fonds/NN
    fond = (location.pathname.match(/\/fonds\/(\d+)/) || [])[1];
    $("#fonds-tree").jstree("deselect_all");
    $("#fonds-tree").jstree("select_node", "#node-" + fond);
    markCurrentNode(true);

    if (location.pathname.split("/").length > 4) {
      unit = location.pathname.split("/").slice(4, 5).pop();
      cleanClassInfo();
      $('#unit-' + unit).parents('tr').addClass('info');
      $("#units-tree-wrapper").scrollTo($("#unit-" + unit).parents('tr'), 800, {
        axis: 'y'
      });
    }
  });

  $('#expand-tree').click(function() {
    // Espandi tutti i nodi dell'albero
    $('#fonds-tree').jstree('open_all');
  });

  $('#collapse-tree').click(function() {
    // Chiudi tutti i nodi dell'albero
    $('#fonds-tree').jstree('close_all');
  });

  function BrowserDetectIsIE()
  {
    return (BrowserDetectGetIEVersion() > 0);
  }

  function BrowserDetectGetIEVersion()
  {
    var match;
    var iev;

    try
    {
      match = navigator.userAgent.match(/(?:MSIE |Trident\/.*; rv:)(\d+)/);
      iev = match ? parseInt(match[1]) : 0;
    }
    catch (e)
    {
      iev = 0;
    }
    return iev;
  }
  
});
