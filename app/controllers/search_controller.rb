class SearchController < ApplicationController

  extend GroupSupport
  include SearchPeriods

  # Righe del foglio di calcolo: oltre, conviene restringere la ricerca
  EXPORT_LIMIT = 5000
  EXPORT_BATCH = 500

  def index
    current_group_identifier_set(params[:group_id])
    if isSearchAvailable?
      prv_load_fond_choices
      prv_search_execute
    else
      redirect_to current_context_searchunavailable_url
    end
  end

  # Risultati della ricerca corrente in un foglio di calcolo (CSV), con gli stessi filtri della pagina
  def export
    return redirect_to(current_context_searchunavailable_url) unless isSearchAvailable?
    prv_load_fond_choices
    rows = nil
    prv_with_query { rows = prv_export_rows }
    return redirect_to(current_context_search_path(request.query_parameters)) if rows.nil?
    send_data SearchExport.new(self, rows).to_csv, :type => "text/csv; charset=utf-8", :filename => "ricerca-#{Date.current.iso8601}.csv"
  end

  def searchunavailable
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)
  end

  private

  # Manticore restituisce al massimo max_matches (1000) risultati: 50 pagine da 20
  SEARCH_PER_PAGE = 20
  SEARCH_MAX_PAGE = 1000 / SEARCH_PER_PAGE

  SEARCH_WEIGHTS = { :display_name => 5, :content => 3, :reference => 3, :notes => 1, :sc2 => 1 }.freeze

  # Campi su cui si può limitare la ricerca (nomi dei campi negli indici, vedi main_index.rb)
  SEARCH_FIELDS = %w[display_name content reference notes sc2].freeze
  SEARCH_MODES = %w[all any phrase].freeze

  # Le query di Sphinx sono pigre: gli errori arrivavano nella vista (errore 500).
  # Una query con sintassi non valida (ad es. una virgoletta non chiusa) viene
  # ripetuta una volta con i caratteri speciali protetti.
  def prv_search_execute
    prv_with_query { prv_search_run }
  end

  def prv_with_query
    @mode = SEARCH_MODES.include?(params[:mode]) ? params[:mode] : "all"
    @field = SEARCH_FIELDS.include?(params[:field]) ? params[:field] : nil
    @query = prv_build_query(params[:q].to_s.downcase, @mode)
    # Senza termini e senza complesso (ad es. "Ricerca avanzata" dal menu) si mostra solo il modulo
    if params[:q].blank? && prv_selected_fond_ids.empty? && prv_period(params[:period]).nil?
      @no_query = true
      current_group_identifier_set(params[:group_id])
      @group = SiteController.get_group_from_params(params, :group_id)
      return
    end
    begin
      yield
    rescue ThinkingSphinx::SyntaxError, ThinkingSphinx::ParseError
      raise if @query_escaped
      @query_escaped = true
      @query = ThinkingSphinx::Query.escape(params[:q].to_s.downcase)
      retry
    end
  rescue ThinkingSphinx::SphinxError => e
    logger.warn "Ricerca non eseguita: #{e.class}: #{e.message}"
    @results = @facets = @other_facets = nil
  end

  # "all": tutte le parole (sintassi di Manticore ammessa, come prima);
  # "any": almeno una parola; "phrase": la frase esatta
  def prv_build_query(text, mode)
    words = text.split.map { |word| ThinkingSphinx::Query.escape(word) }
    case mode
    when "any" then words.join(" | ")
    when "phrase" then words.empty? ? "" : "\"#{words.join(' ')}\""
    else text
    end
  end

  # Complessi principali visibili, per il filtro "nei complessi"; e il complesso di
  # "cerca in questo complesso" (anche un sottocomplesso), se visibile.
  def prv_load_fond_choices
    @fond_choices = Fond.roots.accessible_by(current_ability, :read).order(:name).pluck(:id, :name)
    fond_id = Integer(params[:fond_id].to_s, 10) rescue nil
    @scope_fond = find_public_fond(fond_id, "id, name, ancestry") if fond_id
  rescue ActiveRecord::RecordNotFound
    @scope_fond = nil
  end

  # Complessi scelti: quelli dell'elenco (fonds[]) e "cerca in questo complesso" (fond_id).
  # Il filtro vale per il complesso e per tutti i suoi sottocomplessi.
  def prv_selected_fond_ids
    ids = Array(params[:fonds]) + [@scope_fond&.id]
    ids.filter_map { |id| Integer(id.to_s, 10) rescue nil }.select(&:positive?).uniq.first(50)
  end

  def prv_search_run
    scopes = prv_search_setup
    prv_counts_by_scopes(scopes)
    scopes = prv_chosen_scopes(scopes)

    page = params[:page].to_i.clamp(1, SEARCH_MAX_PAGE)
    @results = ThinkingSphinx.search(@search_text, @search_options.merge(
      # FIXME: diminuire numero di query
      # :sql => {:include => [:first_digital_object, :preferred_name, :preferred_event]},
      :sql => {:include => :first_digital_object},
      :page => page,
      :per_page => SEARCH_PER_PAGE,
      :field_weights => SEARCH_WEIGHTS,
      :excerpts => {
        :before_match    => '<b>',
        :after_match     => '</b>',
        :chunk_separator => ' &#8230; '
      },
      :order => prv_search_order,
      :classes => scopes))

    @results.context[:panes] << ThinkingSphinx::Panes::ExcerptsPane
    @results.to_a # esegue subito la query, così gli errori si gestiscono qui

    if scopes.include?(Unit)
      @facets = Unit.facets(@search_text, @search_options.merge(:with => @search_options[:with].reject{|k, v| k == :root_fond_id}))
      @facets = @facets[:root_fond_id].sort_by{|a| a[1]}.reverse
      if @facets.size > 20
        @other_facets = @facets.slice(20, @facets.size - 1)
        @facets = @facets.slice(0, 19)
      end
    end

    prv_paths_of(@results)
  end

  # Filtri e testo della ricerca (@search_options, @search_text), comuni a pagina e scaricamento.
  # Restituisce i tipi di scheda in cui cercare.
  def prv_search_setup
    starting = Integer(params[:start]) rescue 0
    ending   = Integer(params[:end])   rescue 0

    with = {}
    with[:start_year] = starting..DateTime.now.year unless starting.zero?
    with[:end_year] = 0..ending unless ending.zero?
    # Dalla linea del tempo: schede che coprono anche solo in parte il periodo
    @period = prv_period(params[:period])
    with.merge!(prv_period_filter(@period)) if @period
    # Solo interi: il valore finisce nella query SphinxQL (prima: iniezione SphinxQL)
    root_fond_id = Integer(params[:root_fond_id].to_s, 10) rescue nil
    with[:root_fond_id] = root_fond_id if root_fond_id && root_fond_id > 0
# vedi http://stackoverflow.com/questions/6610426/cancan-thinking-sphinx-current-ability-questions
# negli indici e' stato aggiunto anche group_id in modo da poterlo usare per impostare una condizione di filtro in piu'
    group_id = SearchController.get_group_id_from_params(params, :group_id)
    if group_id != -1
      # Manticore non accetta stringhe nei filtri sugli attributi interi
      with[:group_id] = group_id.to_i
    end
    current_group_identifier_set(params[:group_id])
    @group = SiteController.get_group_from_params(params, :group_id)

    without = {}
    without[:digital_object_id ] = 0 if params[:dob].to_i == 1

    scopes = [Fond, Unit, Creator, Custodian]

    # filtro per complesso: soggetti produttori e conservatori non appartengono a un complesso
    @selected_fond_ids = prv_selected_fond_ids
    if @selected_fond_ids.any?
      with[:fond_ids] = @selected_fond_ids
      scopes = [Fond, Unit]
    end
    # le schede SC2 esistono solo per le unità
    scopes = [Unit] if @field == "sc2"
    @search_options = {:with => with, :without => without}
    @search_options[:conditions] = {@field.to_sym => "(#{@query})"} if @field && @query.present?
    @search_text = @field && @query.present? ? "" : @query
    scopes
  end

  # Confronto per nome: nessun constantize su testo arbitrario
  def prv_chosen_scopes(scopes)
    params[:scope].present? ? scopes.select { |x| x.name == params[:scope].to_s.camelize } : scopes
  end

  def prv_search_order
    params[:sort] ||= 'weight'
    params[:sort] == 'weight' ? 'weight() DESC' : 'order_date ASC'
  end

  def prv_export_rows
    scopes = prv_chosen_scopes(prv_search_setup)
    found = []
    return found if scopes.empty?
    (1..EXPORT_LIMIT / EXPORT_BATCH).each do |page|
      results = ThinkingSphinx.search(@search_text, @search_options.merge(
        :page => page, :per_page => EXPORT_BATCH, :max_matches => EXPORT_LIMIT,
        :field_weights => SEARCH_WEIGHTS, :order => prv_search_order, :classes => scopes)).to_a
      found.concat(results.compact)
      break if results.size < EXPORT_BATCH
    end
    found
  end

# rinominata da counts_by_scopes a prv_counts_by_scopes
  def prv_counts_by_scopes(scopes)
    @counts = ActiveSupport::OrderedHash.new
    scopes.each do |klass|
      facet = klass.facets(@search_text, @search_options.dup)
      @counts[klass.name.downcase.pluralize] = Integer(facet[:class][klass.to_s]) rescue 0
    end
  end

# rinominata da paths_of a prv_paths_of
  def prv_paths_of(results)
    @paths = {}
    results.each do |result|
      path = []
      case result.class.name.downcase
      when 'unit'
        unless @paths.has_key?(result.fond_id)
          result.fond.path_items.each do |fond|
            path << fond.name
          end
          @paths[result.fond_id] = path.join(' / ')
        end
      when 'fond'
        unless @paths.has_key?(result.id)
          result.path_items.each do |fond|
            path << fond.name
          end
          @paths[result.id] = path.join(' / ')
        end
      end
    end
  end

end