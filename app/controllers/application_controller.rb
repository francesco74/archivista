class ApplicationController < ActionController::Base
  # sito in sola consultazione (nessuna rotta che modifica dati): protezione CSRF comunque attiva
  protect_from_forgery with: :exception

  extend GroupSupport

  helper_method :current_group_identifier_get, :group_context_path_get,
                :current_context_root_path, :current_context_search_path, :current_context_searchunavailable_url,
                :current_context_search_export_path, :current_context_timeline_path,
                :current_context_fonds_path,
                :current_context_fond_units_path, :current_context_fond_unit_path, :current_context_fond_unit_url,
                :current_context_creators_path,
                :current_context_custodians_path,
                :current_context_institutions_path,
                :current_context_document_forms_path,
                :current_context_projects_path,
                :current_context_object_path, :current_context_object_url
  helper_method :isSearchAvailable?, :public_site_url

  # Indirizzo pubblico del sito, senza "/" finale: SITE_URL se impostata, altrimenti quello della
  # richiesta. Serve se il sito risponde a più nomi: i motori di ricerca ne devono vedere uno.
  def public_site_url
    Settings.site_url.to_s.strip.chomp("/").presence || request.base_url
  end

  # Complesso visibile al pubblico: pubblicato, non nel cestino e con tutti i complessi
  # superiori pubblicati e non nel cestino (come nell'albero e nell'indice di ricerca).
  # Prima bastava che lo fosse il complesso stesso: un sottocomplesso di un complesso
  # non pubblicato si apriva con l'URL diretto.
  def find_public_fond(id, columns = nil)
    scope = Fond.accessible_by(current_ability, :read)
    scope = scope.select(columns) if columns
    fond = scope.find(id)
    hidden = fond.ancestor_ids.any? && Fond.where(:id => fond.ancestor_ids).where("published = 0 OR trashed = 1").exists?
    raise ActiveRecord::RecordNotFound if hidden
    fond
  end

# --------------------------------------
  def current_ability
    current_ability ||= Ability.new(current_user)
    return current_ability
  end

  def current_user
    user = User.new
    group_id = ApplicationController.get_group_id_from_params(params, :group_id)
    if group_id != -1
      user.group_id = group_id
    end
    return user
  end

# --------------------------------------
  def current_group_identifier_set(group_identifier)
    if group_identifier.nil?
      @current_group_identifier = -1
    else
      @current_group_identifier = group_identifier
    end
  end

# helper methods inizio
  def isSearchAvailable?
    adapter = ActiveRecord::Base.connection_db_config.adapter
    return (adapter == "mysql") || (adapter == "mysql2")
  end


  def current_group_identifier_get
    return @current_group_identifier.nil? ? -1 : @current_group_identifier
  end

  def group_context_path_get
    return prv_is_group_context? ? "/groups/" + current_group_identifier_get.to_s : ""
  end

  def current_context_root_path
    return prv_is_group_context? ? group_context_path_get + "/" : "/"
  end

  def current_context_search_path(options = {})
    return prv_is_group_context? ? group_search_path(current_group_identifier_get, options) : search_path(options)
  end

  def current_context_search_export_path(options = {})
    return prv_is_group_context? ? group_search_export_path(current_group_identifier_get, options) : search_export_path(options)
  end

  def current_context_timeline_path(options = {})
    return prv_is_group_context? ? group_timeline_path(current_group_identifier_get, options) : timeline_path(options)
  end

  def current_context_searchunavailable_url
    return prv_is_group_context? ? group_searchunavailable_url(current_group_identifier_get) : searchunavailable_url
  end

  def current_context_fonds_path
    return prv_is_group_context? ? group_fonds_path(current_group_identifier_get) : fonds_path
  end

  def current_context_fond_units_path
    return prv_is_group_context? ? group_fond_units_path(current_group_identifier_get) : fond_units_path
  end
  def current_context_fond_unit_path(fond_id, unit)
    return prv_is_group_context? ? group_fond_unit_path(current_group_identifier_get, fond_id, unit) : fond_unit_path(fond_id, unit)
  end
  def current_context_fond_unit_url(fond_id, unit)
    return prv_is_group_context? ? group_fond_unit_url(current_group_identifier_get, fond_id, unit) : fond_unit_url(fond_id, unit)
  end

  def current_context_creators_path
    return prv_is_group_context? ? group_creators_path(current_group_identifier_get) : creators_path
  end

  def current_context_custodians_path
    return prv_is_group_context? ? group_custodians_path(current_group_identifier_get) : custodians_path
  end

  def current_context_institutions_path
    return prv_is_group_context? ? group_institutions_path(current_group_identifier_get) : institutions_path
  end

  def current_context_document_forms_path
    return prv_is_group_context? ? group_document_forms_path(current_group_identifier_get) : document_forms_path
  end

  def current_context_projects_path
    return prv_is_group_context? ? group_projects_path(current_group_identifier_get) : projects_path
  end


  def current_context_object_path(object)
    return prv_is_group_context? ? send("group_#{object.class.name.underscore}_path", current_group_identifier_get, object) : send("#{object.class.name.underscore}_path", object)
  end
  def current_context_object_url(object)
    return prv_is_group_context? ? send("group_#{object.class.name.underscore}_url", current_group_identifier_get, object) : send("#{object.class.name.underscore}_url", object)
  end
# helper methods fine

  private

  def prv_is_group_context?
    return current_group_identifier_get != -1
  end

end

