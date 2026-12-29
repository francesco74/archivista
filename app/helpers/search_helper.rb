module SearchHelper

  # Parametri della ricerca corrente (solo query string) per costruire i link:
  # in Rails 5 params è un ActionController::Parameters e non va passato a url_for.
  URL_OPTION_KEYS = %w[controller action format host protocol port only_path script_name anchor subdomain domain].freeze

  # Come prima, i parametri del percorso (group_id in /groups/:group_id/search) restano nei
  # link: è così che la ricerca filtrata per gruppo mantiene il contesto.
  def search_query(extra = {})
    request.path_parameters.merge(request.query_parameters).
      stringify_keys.except(*URL_OPTION_KEYS).symbolize_keys.merge(extra)
  end

  def orders
    ['weight', 'order_date']
  end

  def switch_order(current)
    content = []
    orders.each do |order|
      get = search_query(:sort => order)
      content << link_to_unless(current == order, t(order), search_path(get))
    end
    content.join(' | ').html_safe
  end

  def rejectable_keys
    ['page', 'scope', 'root_fond_id']
  end

  # Estratto con i termini evidenziati: dalla descrizione principale o, se lì non ci sono,
  # dagli altri campi indicizzati (segnature, note, schede SC2...).
  # Con il nome del campo: il testo può contenere una data diversa da quella accanto al titolo.
  def search_snippet(result, main_field)
    main = result.excerpts.public_send(main_field).to_s
    extra = main.include?("<b>") || !result.respond_to?(:search_extra_text) ? "" : result.excerpts.search_extra_text.to_s
    label, text = extra.include?("<b>") ? ["Altri campi", extra] : [SNIPPET_LABELS.fetch(main_field), main]
    return if text.blank?
    content_tag(:span, "#{label}: ", :class => "snippet-field") + sanitize(text)
  end
  SNIPPET_LABELS = { :content => "Contenuto", :description => "Descrizione", :history => "Storia" }.freeze

  # OPTIMIZE: rendere omogeneo il codice (ora ci sono approcci diversi per casi simili).
  # Vedi OPTIMIZE successivo.
  def filter_by_scope(klass)
    get = search_query(:scope => klass.singularize, :page => nil)
    link_to_unless(params[:scope] == klass.singularize, "#{t(klass)}", search_path(get))
  end

  def remove_filters
    if params.include?(:scope)
      get = search_query.reject {|k, v| rejectable_keys.include?(k.to_s)}
      link_to "Rimuovi tutti i filtri", search_path(get)
    end
  end

  # OPTIMIZE: forse piu' comodo spostare nella vista o in un partial. Vedremo.
  def units_facets(facets)
    content = ""
    ids = []
    names = {}

    facets.each_with_index do |root_fond, index|
      ids <<  root_fond[0]
    end

    Fond.select("id, name").where("id IN (?)", ids).each do |f|
      names[f.id] = f.name
    end

    facets.each_with_index do |root_fond, index|
      name = names[root_fond[0]]
      get = search_query(:root_fond_id => root_fond[0], :page => nil)

      content += "<li>"
      content += link_to_unless(params[:root_fond_id] == root_fond[0].to_s, "#{name}", search_path(get))
      content += "&nbsp;<em>(#{number_with_delimiter(root_fond[1])})</em>&nbsp;"
      content += link_to(raw("&times;"), search_path(get.merge({:root_fond_id => nil})), :class => "filter-remove", :'aria-label' => "Togli il filtro #{name}") if params[:root_fond_id] == root_fond[0].to_s
      content += "</li>"
    end
    content.html_safe
  end

  def url_builder(entity)
    klass = entity.class.name.downcase
    url = case klass
    when 'unit'
      Rails.application.routes.url_helpers.send("fond_unit_path", entity.fond_id, entity.id)
    else
      Rails.application.routes.url_helpers.send("#{klass}_path", entity.id)
    end
    request.protocol + request.host_with_port + url
  end

end