/* PJAX bindings */
$(document).pjax('a.load-fond', '#fonds-wrapper');
$(document).pjax('a.load-units', '#units-tree');
$(document).pjax('a.load-unit', '#units-wrapper');

$(document).ready(function() {
/* Upgrade 2.2.0 inizio */
/*
  $('form').on("click", "#search-button, #global-button", function(event){
    if ($('input[name="q"]').val() === "") {
      event.preventDefault();
      $("#empty-query").modal('show');
    }
  });
*/
/* Upgrade 2.2.0 fine */

/* Upgrade 2.2.0 inizio */
// cambiato 3000 in 6000
	$('.carousel').carousel({
		 interval: 6000
	});

	// Accessibilità (WCAG 2.2.2): pulsante per fermare lo scorrimento automatico;
	// il carosello si ferma anche quando il focus della tastiera è al suo interno.
	$('.carousel').each(function() {
		var $carousel = $(this);
		var $button = $carousel.find('.carousel-pause');
		var paused = false;
		$button.on('click', function() {
			paused = !paused;
			$carousel.carousel(paused ? 'pause' : 'cycle');
			$button.text(paused ? 'Riprendi' : 'Pausa').attr('aria-pressed', paused ? 'true' : 'false');
		});
		$carousel.on('focusin', function() { $carousel.carousel('pause'); });
		$carousel.on('focusout', function() { if (!paused) { $carousel.carousel('cycle'); } });
	});
/* Upgrade 2.2.0 fine */

});