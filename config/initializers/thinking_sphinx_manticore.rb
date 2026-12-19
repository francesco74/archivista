# Manticore: i conteggi dei filtri (facet) usano count(DISTINCT), che oltre la soglia
# distinct_precision_threshold (predefinita 3500) è approssimato. Thinking Sphinx 5 non
# conosce questa opzione: la si aggiunge a quelle inviate a ogni query (valore in
# config/thinking_sphinx.yml).
unless ThinkingSphinx::Middlewares::SphinxQL::SELECT_OPTIONS.include?(:distinct_precision_threshold)
  ThinkingSphinx::Middlewares::SphinxQL::SELECT_OPTIONS << :distinct_precision_threshold
end

# Manticore: in SHOW META "total" è il numero di righe restituite dalla query (una pagina),
# mentre Sphinx 2.2 vi metteva tutti i risultati raggiungibili (fino a max_matches).
# Il numero di pagine si calcola quindi da total_found, limitato a max_matches come prima.
module ManticoreTotalPages
  def total_pages
    found = search.meta['total_found']
    return super if found.nil?

    max_matches = search.options[:max_matches] ||
                  ThinkingSphinx::Configuration.instance.settings['max_matches'] || 1000
    @total_pages ||= ([found.to_i, max_matches.to_i].min / search.per_page.to_f).ceil
  end

  # alias del metodo originale
  def page_count; total_pages; end
  def num_pages;  total_pages; end
end
ThinkingSphinx::Masks::PaginationMask.prepend(ManticoreTotalPages)
