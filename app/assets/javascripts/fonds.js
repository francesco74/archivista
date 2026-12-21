$(document).ready(function() {
  // RAILS_ENV=production rake assets:precompile per ricompilare

  $.jstree._themes = '/assets/jsTree/themes/';

  // Albero a fianco del contenuto solo su schermi larghi (breakpoint lg di Bootstrap Italia);
  // sotto, l'albero è un pannello richiudibile sopra il contenuto.
  var wideScreen = window.matchMedia('(min-width: 992px)');

  // La larghezza dell'albero la decide il CSS (flex); jQuery UI resizable imposta anche
  // l'altezza, che va tolta
  function reprocessWidths() {
    $('#fonds-tree-wrapper').css('height', '');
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

/* Upgrade 2.0.0 inizio */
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
/* Upgrade 2.0.0 fine */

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
/* Upgrade 2.0.0 inizio */
//        url: "/fonds/" + initial_node_id + "/tree.json"
/* Upgrade 2.0.0 fine */
        url: group_context_path + "/fonds/" + initial_node_id + "/tree.json"
      }
    }
  }).bind("loaded.jstree", function() {
/* Upgrade 2.0.0 inizio */
    $(this).jstree('open_all');

    var isIE;
    isIE = BrowserDetectIsIE();
/* Upgrade 2.0.0 fine */
    $(this).find('a.changeable').each(function() {
      $(this).addClass('load-' + suffix);
      if (suffix === 'units') {
        $(this).attr("href", $(this).attr("href") + '/' + suffix);
      }

      var units_count = $(this).parent("li").data('units');
      if (units_count !== 0) {
        $(this).append(' <em>(' + units_count + ' di primo livello)</em>');
      }
      
/* Upgrade 2.0.0 inizio */
      if (isIE) $(this).on("click", function() { window.location.href = $(this).attr("href"); return false; } );
/* Upgrade 2.0.0 fine */
    });

/* Upgrade 2.0.0 inizio */
    var units;
/* Upgrade 2.0.0 fine */
    units = $("#node-" + initial_node_id).data('units');
    //disable_units_link(units);
  });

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
/* Upgrade 2.0.0 inizio */
// sembra sia inutile
/*
  $('#units-tree').on('pjax:end', function() {
    $that = $('#units-tree').find('a.load-unit').first();
    if ($that.length !== 0) {
      $.pjax({
        // Upgrade 2.0.0 inizio per gestione gruppi 
        // url: '/fonds/' + $that.data('fond-id') + '/units/' + $that.data('id'),
        url: group_context_path + '/fonds/' + $that.data('fond-id') + '/units/' + $that.data('id'),
        // Upgrade 2.0.0 fine 
        container: '#units-wrapper'
      });
      $("#units-tree-wrapper").scrollTo($("#unit-" + $that.data('id')).parents('tr'), 800, {
        axis: 'y'
      });
    } else {
      $("#units-wrapper").html('');
    }
  });
/* Upgrade 2.0.0 fine */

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
    fond = location.pathname.split("/").slice(2, 3).pop();
    $("#fonds-tree").jstree("deselect_all");
    $("#fonds-tree").jstree("select_node", "#node-" + fond);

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

/* Upgrade 2.0.0 inizio */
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
/* Upgrade 2.0.0 fine */
  
});
