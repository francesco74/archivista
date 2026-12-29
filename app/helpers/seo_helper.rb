# Dati per i motori di ricerca nell'intestazione delle pagine: indirizzo principale, descrizione,
# anteprima per i social e dati strutturati (schema.org, tipi per gli archivi).
module SeoHelper
  # Scheda mostrata dalla pagina, o nil (elenchi, home, ricerca)
  def seo_record
    return unless action_name == "show"
    case controller_name
    when "units" then @unit
    when "fonds" then @fond
    when "creators" then @creator
    when "custodians" then @custodian
    when "institutions" then @institution
    when "document_forms" then @document_form
    when "projects" then @project
    end
  end

  # La stessa scheda si apre anche sotto /groups/N: l'indirizzo principale è quello senza gruppo.
  # Gli elenchi di un gruppo sono invece pagine diverse e restano come sono. Dei parametri conta
  # solo il numero di pagina.
  def canonical_url
    path = seo_record ? record_path(seo_record) : request.path
    page = params[:page].to_s
    path += "?page=#{page}" if seo_record.nil? && page.match?(/\A[1-9]\d*\z/) && page != "1"
    public_site_url + path
  end

  def record_path(record)
    record.is_a?(Unit) ? fond_unit_path(record.fond_id, record) : polymorphic_path(record)
  end

  # Le pagine della ricerca sono infinite e cambiano sempre: non vanno indicizzate
  def noindex?
    controller_name == "search"
  end

  def meta_description
    record = seo_record
    text = if record
      %i[content description abstract history note].filter_map { |f| plain_text(record.try(f)).presence if record.has_attribute?(f) }.first ||
        [record_title(record), record_dates(record), record.is_a?(Unit) ? @fond.name : nil].compact.join(", ")
    elsif controller_name == "site" || controller_name == "groups"
      [header_site_name, header_tagline || header_owner_name].compact.join(". ")
    end
    truncate(text, :length => 200, :separator => " ", :escape => false) if text.present?
  end

  def record_title(record)
    (record.try(:display_name).presence || record.try(:name)).to_s.squish.presence || "[senza titolo]"
  end

  def record_dates(record)
    record.preferred_event.try(:full_display_date).presence if record.respond_to?(:preferred_event)
  end

  # Textile -> testo semplice, su una riga
  def plain_text(value)
    return "" if value.blank?
    CGI.unescapeHTML(strip_tags(textilize(value))).squish
  end

  # Prima immagine pubblicata della scheda, per l'anteprima dei link
  def share_image_url
    return unless seo_record.respond_to?(:digital_objects)
    image = seo_record.digital_objects.find { |object| object.published && object.is_image? }
    URI.join(public_site_url + "/", image.asset.url(:large)).to_s if image
  end

  # --- Dati strutturati ---

  def structured_data
    record = seo_record
    return unless record
    data = { "@context" => "https://schema.org", "@type" => schema_type(record), "@id" => canonical_url,
             "url" => canonical_url, "name" => record_title(record), "description" => meta_description }
    data["image"] = share_image_url
    case record
    when Fond, Unit
      data["temporalCoverage"] = record_dates(record)
      data["identifier"] = record.reference_number.presence if record.is_a?(Unit)
      data["isPartOf"] = parent_structured_data(record)
      root = @fond.is_root? ? @fond : @fond.root
      data["holdingArchive"] = root.custodians.select { |c| c.published && c.preferred_name }.map { |c| linked_data(c) }.presence
    when Custodian
      data["address"] = record.headquarter_address.presence
    end
    data.compact
  end

  def schema_type(record)
    case record
    when Fond, Unit then "ArchiveComponent"
    when Custodian then "ArchiveOrganization"
    when Creator then record.is_corporate? ? "Organization" : (record.is_person? ? "Person" : "Thing")
    when Institution then "Organization"
    when Project then "Project"
    else "Thing"
    end
  end

  def parent_structured_data(record)
    parent = record.is_a?(Unit) ? @fond : record.parent
    linked_data(parent) if parent
  end

  def linked_data(record)
    { "@type" => schema_type(record), "@id" => public_site_url + record_path(record), "name" => record_title(record) }
  end

  # json_escape: un "</script>" nei dati non può chiudere il blocco
  def structured_data_tag
    data = structured_data
    content_tag(:script, json_escape(data.to_json).html_safe, :type => "application/ld+json") if data
  end
end
