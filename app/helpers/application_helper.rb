module ApplicationHelper

	def application_name
		case Settings.app_edition
			when "standalone"
				app_name = "#{Settings.standalone_app_name}"
			else
				app_name = "#{Settings.server_app_name}"
		end
		return app_name
	end
	def application_version
		case Settings.app_edition
			when "standalone"
				app_version = "#{Settings.standalone_app_version}"
			else
				app_version = "#{Settings.server_app_version}"
		end
		return app_version
	end
	def site_name
		case Settings.app_edition
			when "standalone"
				site_name = "#{Settings.standalone_site_name}"
			else
				site_name = "#{Settings.server_site_name}"
		end
		return site_name
	end
	def site_short_name
		case Settings.app_edition
			when "standalone"
				site_short_name = "#{Settings.standalone_site_short_name}"
			else
				site_short_name = "#{Settings.server_site_short_name}"
		end
		return site_short_name
	end
	def site_version
		case Settings.app_edition
			when "standalone"
				site_version = "#{Settings.standalone_site_version}"
			else
				site_version = "#{Settings.server_site_version}"
		end
		return site_version
	end
	def site_name_and_version
    v = site_version
    s = (v.blank? ? site_name : site_name + "&nbsp;" + v)
    return s
	end

  # Icona di Bootstrap Italia (sprite SVG in public/bootstrap-italia). Decorativa: il testo
  # accessibile va sul link o pulsante che la contiene.
  def it_icon(name, css = nil)
    href = "#{public_asset('/bootstrap-italia/svg/sprites.svg')}#it-#{name}"
    content_tag(:svg, tag.use(href: href), class: ["icon", css].compact.join(" "), 'aria-hidden': "true", focusable: "false")
  end

  # File in public/ con "?v=" e l'impronta del contenuto (vedi PublicFolderAssets)
  def public_asset(path)
    PublicFolderAssets.versioned(path)
  end

  # Impostazioni di "Sito pubblico" (Archimista), lette una volta per pagina
  def site_setting
    return @site_setting if defined?(@site_setting)
    @site_setting = SiteSetting.current
  end

  # Millisecondi per immagine se in "Sito pubblico" è acceso lo scorrimento automatico, altrimenti
  # nil (anche con un database in cui Archimista non ha ancora aggiunto le colonne).
  def carousel_interval_ms
    return unless site_setting&.has_attribute?(:carousel_autoplay)
    # se la colonna è stata aggiunta dopo l'avvio di Archivista il valore arriva come 0 o 1
    return unless ActiveModel::Type::Boolean.new.cast(site_setting[:carousel_autoplay])
    [site_setting[:carousel_interval].to_i, 5].max * 1000
  end

  # Logo dell'intestazione: quello del gruppo, se si consulta un gruppo che ne ha uno; poi quello
  # caricato in "Sito pubblico"; altrimenti il logo predefinito (public/images/logo.jpg)
  def header_logo_url
    group_logo = @group.logo_images.order(:position).first if @group
    if group_logo
      group_logo.asset(:logo)
    elsif site_setting&.logo.present?
      site_setting.logo.url(:header)
    else
      public_asset('/images/logo.jpg')
    end
  end

  # Testi dell'intestazione: da "Sito pubblico" o, se vuoti, dalle variabili d'ambiente
  def header_owner_name
    site_setting&.owner_name.presence || Settings.header_owner_name.presence
  end

  def header_owner_url
    site_setting&.owner_url.presence || Settings.header_owner_url.presence
  end

  def header_tagline
    site_setting&.tagline.presence || Settings.site_tagline.presence
  end

  # Nome mostrato nell'intestazione: quello del gruppo, se si consulta un gruppo
  def header_site_name
    (@group.nil? || @group.site_caption.blank?) ? site_name : @group.site_caption
  end

  # Voci del menu principale: [chiave di traduzione, percorso]
  def main_menu_items
    [
      ['fonds', current_context_fonds_path],
      ['creators', current_context_creators_path],
      ['custodians', current_context_custodians_path],
      ['institutions', current_context_institutions_path],
      ['document_forms', current_context_document_forms_path],
      ['projects', current_context_projects_path],
      (['timeline', current_context_timeline_path] if isSearchAvailable?)
    ].compact
  end

  def fluid_layout?
    ["fonds", "units"].include?(controller_name) && action_name == "show"
  end

  def container_class
    fluid_layout? ? "container-fluid" : "container"
  end

  def title(page_title)
    content_for (:title) { page_title }
  end

  def active_if(controller, match)
    " active " if controller == match
  end

  # Sigle di blocco Textile a inizio riga ("p. ", "h3. ", "bq. "...): nei dati archivistici sono
  # abbreviazioni ("p. 1" = pagina 1) e RedCloth le toglieva. Lo spazio diventa un'entità, così
  # restano testo. Nessuna barra di Archimista inserisce queste sigle.
  TEXTILE_BLOCK_SIGNATURE = /^(p|h[1-6]|bq|bc|pre|fn\d+|notextile|clear|dl|table)([<>=()\[\]{}\w\-#.]*)\. /

  def textilize(text)
    return "" if text.nil?
    text = text.to_s.gsub(TEXTILE_BLOCK_SIGNATURE) { "#{$1}#{$2}.&#32;" }
    sanitize(RedCloth.new(text).to_html)
  end

  def textilize_with_entities(text)
    text = text.gsub(/\[/, "&#91;").gsub(/\]/, "&#93;").
      gsub(/\-/, "&#8722;").
      gsub(/\+/, "&#43;")
    textilize(escape_once(text)).gsub("&amp;#", "&#")
  end

  # Collegamento a un indirizzo inserito nelle schede (URL di complessi, unità, soggetti, progetti):
  # solo http/https. Un altro schema (javascript:, data:...), arrivato ad esempio da un import aef,
  # resta testo. link_to inoltre esegue l'escape delle virgolette nell'attributo href.
  SAFE_LINK_URL = %r{\Ahttps?://}i
  def external_link(url, text = url, options = {})
    url = url.to_s.strip
    return h(text) unless SAFE_LINK_URL.match?(url)
    link_to(text, url, { :target => "_blank", :rel => "noopener" }.merge(options))
  end

  def show_item(item, options=['', ''], translate=nil)
    if item.present?
      string = translate.present? ? t(item) : item
      # options contiene markup dell'applicazione, item dati degli utenti
      sanitize(options[0] + string.to_s + options[1])
    else
      ""
    end
  end

  # Indirizzo dell'originale sul server IIIF (Cantaloupe), come "Copia link IIIF" di Archimista:
  # IIIF_SERVER_URL seguito dal percorso del file con le "/" codificate. nil se non configurato.
  def iiif_image_url(digital_object)
    base = Settings.iiif_server_url.to_s.strip
    return if base.empty?
    path = digital_object.asset.url(:original, :timestamp => false).delete_prefix(Settings.digital_objects_host.to_s)
    "#{base.chomp('/')}/#{path.delete_prefix('/').gsub('/', '%2f')}"
  end

  # Immagini pubblicate della scheda per il visualizzatore con zoom; la copia ridotta serve se
  # il server IIIF non risponde
  def zoomable_images(record)
    record.digital_objects.select { |object| object.published && object.is_image? }.filter_map do |object|
      url = iiif_image_url(object)
      { :iiif => "#{url}/info.json", :large => object.asset.url(:large), :title => object.title.to_s } if url
    end
  end

  # ShowEditor
  def show_editor(object)
    string = ""
    string += "#{h(object.editing_type.capitalize)}: " unless object.editing_type.blank?
    string += h(object.name)
    string += " (#{h(object.qualifier)})" unless object.qualifier.blank?
    string += " - <span>#{t('edited_at')}: #{l object.edited_at, :format => :long}</span>" unless object.edited_at.blank?
    string
  end

  def formatted_source(source)
    if source.use_legacy?
      source.legacy_description.gsub(/<C>|<N>|<T>|<CR>/i, '')
    else
      [
        source.author,
        (source.title.present? ? content_tag(:em, source.title) : nil),
        source.publisher,
        source.date_string
      ].
        delete_if{|fragment| fragment.blank?}.
        join(", ")
    end
  end

  def formatted_editor(editor)
    [
      editor.name,
      (editor.qualifier.present? ? editor.qualifier : nil),
      (editor.editing_type.present? ? editor.editing_type : nil)
    ].
      delete_if{|fragment| fragment.blank?}.
      join(", ")
  end

  def formatted_custodian_building(building)
    [
      building.address,
      building.postcode,
      building.city,
      building.country
    ].
      delete_if{|fragment| fragment.blank?}.
      join(" ")
  end

  def permalink(object)
    # l'indirizzo pubblico (SITE_URL), non quello da cui si sta guardando la pagina
    path = object.is_a?(Unit) ? current_context_fond_unit_path(object.fond_id, object) : current_context_object_path(object)
    content = link_to(public_site_url + path, public_site_url + path)
    citation_box(object) + content_tag(:p, :id => "permalink") do
      "Link risorsa: #{content}".html_safe
    end
  end

end
